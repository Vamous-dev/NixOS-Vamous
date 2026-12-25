// AltMoveAllStops.cpp  (v3, 22.12.2026)
// Hold the chosen shortcut (default ALT) while dragging ONE stop in the DOM or a chart:
// the other working stops on the same side (same symbol + trade account as this chart) follow.
//
// v3: move modes, stop filters, protection rules, hold/toggle/always trigger, sound, on-chart status, and
//     shared settings: change an input in ONE chart and every chart in every Sierra instance takes it over
//     (file C:\SierraChart\Data\AltMoveAllStops.cfg). All charts see the same stops, so different settings
//     per chart would conflict.
//
// Needs: Trade >> Auto Trading Enabled - Global  AND  Trade >> Auto Trading Enabled - Chart
// (needed for ACSIL to modify orders; this study never submits new orders and never cancels orders).

#include "sierrachart.h"
#include <windows.h>
#include <map>
#include <vector>
#include <algorithm>
#include <cmath>

SCDLLName("Alt Move All Stops")

namespace
{
	const char* const SETTINGS_FILE = "C:\\SierraChart\\Data\\AltMoveAllStops.cfg";
	const char* const KEY_NAMES =
		"None;A;B;C;D;E;F;G;H;I;J;K;L;M;N;O;P;Q;R;S;T;U;V;W;X;Y;Z;"
		"F1;F2;F3;F4;F5;F6;F7;F8;F9;F10;F11;F12;Space;Tab";

	enum { MODE_SAME_PRICE = 0, MODE_KEEP_DISTANCE = 1 };
	enum { FILTER_ALL = 0, FILTER_SAME_LEVEL = 1, FILTER_WITHIN_RANGE = 2 };
	enum { TRIGGER_HOLD = 0, TRIGGER_TOGGLE = 1, TRIGGER_ALWAYS = 2 };
	enum { DIR_BOTH = 0, DIR_TIGHTEN_ONLY = 1 };
	enum { STATUS_AUTO = 0, STATUS_ALWAYS = 1, STATUS_OFF = 2 };

	enum InputType { T_BOOL, T_LIST, T_INT, T_COLOR };
	struct SharedInput { int Index; InputType Type; int Min; int Max; };

	// All inputs are shared.
	const SharedInput SHARED[] = {
		{0, T_BOOL, 0, 1}, {1, T_LIST, 0, 2}, {2, T_INT, 100, 5000}, {3, T_BOOL, 0, 1}, {4, T_BOOL, 0, 1},
		{5, T_BOOL, 0, 1}, {6, T_LIST, 0, 3}, {7, T_LIST, 0, 40}, {8, T_LIST, 0, 2}, {9, T_LIST, 0, 1},
		{10, T_LIST, 0, 2}, {11, T_INT, 0, 1000}, {12, T_INT, 0, 100}, {13, T_INT, -100, 100}, {14, T_LIST, 0, 1},
		{15, T_INT, 0, 1000}, {16, T_INT, 0, 5000}, {17, T_INT, 0, 150}, {18, T_LIST, 0, 2}, {19, T_INT, 1, 150},
		{20, T_INT, 1, 100}, {21, T_INT, 6, 72}, {22, T_COLOR, 0, 0}, {23, T_COLOR, 0, 0}
	};
	const int NUM_SHARED = sizeof(SHARED) / sizeof(SHARED[0]);

	struct StopCache
	{
		double Price = 0.0;       // last known stop price
		__int64 SyncUntil = 0;    // >0: we sent a modify, ignore changes until done/expired
		double SyncTarget = 0.0;
	};
	typedef std::map<t_InternalOrderIDType, StopCache> StopMap;

	struct Handled { double Price; __int64 Time; };

	// Shared by all charts in this Sierra instance (the DLL is loaded once per process).
	std::map<t_InternalOrderIDType, __int64> g_SyncedAt;       // follower -> time of our last modify
	std::map<t_InternalOrderIDType, Handled> g_LeaderHandled;  // dragged stop -> price already processed
	std::map<int, bool> g_ToggleOn;                            // shortcut -> toggle state
	std::map<int, bool> g_ToggleKeyWasDown;

	bool ThisInstanceIsForeground()
	{
		HWND h = GetForegroundWindow();
		if (!h) return false;
		DWORD pid = 0;
		GetWindowThreadProcessId(h, &pid);
		return pid == GetCurrentProcessId();
	}

	bool IsStopType(int t, bool IncludeStopLimit)
	{
		return t == SCT_ORDERTYPE_STOP
			|| (IncludeStopLimit && (t == SCT_ORDERTYPE_STOP_LIMIT || t == SCT_ORDERTYPE_STOP_LIMIT_CLIENT_SIDE));
	}

	const char* ModName(int Idx) { return Idx == 0 ? "Alt" : (Idx == 1 ? "Ctrl" : "Shift"); }
	int ModVK(int Idx) { return Idx == 0 ? VK_MENU : (Idx == 1 ? VK_CONTROL : VK_SHIFT); }
	bool IsDown(int VK) { return VK != 0 && (GetAsyncKeyState(VK) & 0x8000) != 0; }

	// 0 none, 1..26 A..Z, 27..38 F1..F12, 39 Space, 40 Tab
	int ExtraVK(int Idx)
	{
		if (Idx >= 1 && Idx <= 26) return 'A' + (Idx - 1);
		if (Idx >= 27 && Idx <= 38) return VK_F1 + (Idx - 27);
		if (Idx == 39) return VK_SPACE;
		if (Idx == 40) return VK_TAB;
		return 0;
	}

	SCString ExtraName(int Idx)
	{
		SCString Name;
		if (Idx >= 1 && Idx <= 26) Name.Format("%c", 'A' + Idx - 1);
		else if (Idx >= 27 && Idx <= 38) Name.Format("F%d", Idx - 26);
		else if (Idx == 39) Name = "Space";
		else if (Idx == 40) Name = "Tab";
		return Name;
	}

	int ReadInput(SCStudyInterfaceRef sc, const SharedInput& S)
	{
		SCInputRef In = sc.Input[S.Index];
		switch (S.Type)
		{
		case T_BOOL: return In.GetYesNo() ? 1 : 0;
		case T_LIST: return static_cast<int>(In.GetIndex());
		case T_COLOR: return static_cast<int>(In.GetColor());
		default: return In.GetInt();
		}
	}

	void WriteInput(SCStudyInterfaceRef sc, const SharedInput& S, int Value)
	{
		SCInputRef In = sc.Input[S.Index];
		switch (S.Type)
		{
		case T_BOOL: In.SetYesNo(Value ? 1 : 0); break;
		case T_LIST: In.SetCustomInputIndex(Value); break;
		case T_COLOR: In.SetColor(static_cast<uint32_t>(Value)); break;
		default: In.SetInt(Value); break;
		}
	}

	bool ReadSettingsFile(int* Values)
	{
		FILE* f = nullptr;
		if (fopen_s(&f, SETTINGS_FILE, "rb") != 0 || f == nullptr)
			return false;
		char Buffer[2048] = {0};
		const size_t Read = fread(Buffer, 1, sizeof(Buffer) - 1, f);
		fclose(f);
		Buffer[Read] = '\0';

		int Found = 0;
		for (int i = 0; i < NUM_SHARED; ++i)
		{
			char Key[16];
			sprintf_s(Key, sizeof(Key), "\nIn%d=", SHARED[i].Index + 1);
			const char* p = strstr(Buffer, Key);
			if (p == nullptr)
				return false;   // incomplete file: ignore it
			int v = atoi(p + strlen(Key));
			if (SHARED[i].Type != T_COLOR)
				v = (std::min)((std::max)(v, SHARED[i].Min), SHARED[i].Max);
			Values[i] = v;
			++Found;
		}
		return Found == NUM_SHARED;
	}

	bool WriteSettingsFile(const int* Values)
	{
		char TempPath[MAX_PATH];
		sprintf_s(TempPath, sizeof(TempPath), "%s.%lu.tmp", SETTINGS_FILE, GetCurrentProcessId());
		FILE* f = nullptr;
		if (fopen_s(&f, TempPath, "wb") != 0 || f == nullptr)
			return false;
		fputs("AltMoveAllStops v3\n", f);
		for (int i = 0; i < NUM_SHARED; ++i)
			fprintf(f, "In%d=%d\n", SHARED[i].Index + 1, Values[i]);
		fclose(f);
		return MoveFileExA(TempPath, SETTINGS_FILE, MOVEFILE_REPLACE_EXISTING) != 0;
	}

	// Names, lists, limits and (for new inputs) default values.
	// Sierra keeps the old input list for studies that were already on a chart, so this also runs once at runtime.
	void ConfigureInputs(SCStudyInterfaceRef sc, bool SetValues)
	{
		SCInputRef In_Enabled     = sc.Input[0];  // In:1
		SCInputRef In_Modifier    = sc.Input[1];  // In:2
		SCInputRef In_KeyWindowMs = sc.Input[2];  // In:3
		SCInputRef In_StopLimit   = sc.Input[3];  // In:4
		SCInputRef In_Log         = sc.Input[4];  // In:5
		SCInputRef In_Debug       = sc.Input[5];  // In:6
		SCInputRef In_Modifier2   = sc.Input[6];  // In:7
		SCInputRef In_ExtraKey    = sc.Input[7];  // In:8
		SCInputRef In_Trigger     = sc.Input[8];  // In:9
		SCInputRef In_Mode        = sc.Input[9];  // In:10
		SCInputRef In_Filter      = sc.Input[10]; // In:11
		SCInputRef In_FilterTicks = sc.Input[11]; // In:12
		SCInputRef In_MaxStops    = sc.Input[12]; // In:13
		SCInputRef In_Stagger     = sc.Input[13]; // In:14
		SCInputRef In_Direction   = sc.Input[14]; // In:15
		SCInputRef In_MinDistance = sc.Input[15]; // In:16
		SCInputRef In_Cooldown    = sc.Input[16]; // In:17
		SCInputRef In_Sound       = sc.Input[17]; // In:18
		SCInputRef In_Status      = sc.Input[18]; // In:19
		SCInputRef In_StatusX     = sc.Input[19]; // In:20
		SCInputRef In_StatusY     = sc.Input[20]; // In:21
		SCInputRef In_FontSize    = sc.Input[21]; // In:22
		SCInputRef In_ColorOn     = sc.Input[22]; // In:23
		SCInputRef In_ColorOff    = sc.Input[23]; // In:24

		bool WasNew[24];
		for (int i = 0; i < 24; ++i)
			WasNew[i] = sc.Input[i].Name.GetLength() == 0;

		In_Enabled.Name = "Enabled";
		if (SetValues || WasNew[0])
			In_Enabled.SetYesNo(1);

		In_Modifier.Name = "Shortcut: Modifier 1";
		In_Modifier.SetCustomInputStrings("Alt;Ctrl;Shift");
		if (SetValues || WasNew[1])
			In_Modifier.SetCustomInputIndex(0);

		In_KeyWindowMs.Name = "Shortcut: Key Grace Window (ms)";
		if (SetValues || WasNew[2])
			In_KeyWindowMs.SetInt(1500);
		In_KeyWindowMs.SetIntLimits(100, 5000);

		In_StopLimit.Name = "Stops: Include Stop-Limit Orders";
		if (SetValues || WasNew[3])
			In_StopLimit.SetYesNo(1);

		In_Log.Name = "Log: Moves to Message Log";
		if (SetValues || WasNew[4])
			In_Log.SetYesNo(1);

		In_Debug.Name = "Log: Debug (Key, Stops, Moves)";
		if (SetValues || WasNew[5])
			In_Debug.SetYesNo(0);

		In_Modifier2.Name = "Shortcut: Modifier 2 (optional)";
		In_Modifier2.SetCustomInputStrings("None;Alt;Ctrl;Shift");
		if (SetValues || WasNew[6])
			In_Modifier2.SetCustomInputIndex(0);

		In_ExtraKey.Name = "Shortcut: Extra Key (optional)";
		In_ExtraKey.SetCustomInputStrings(KEY_NAMES);
		if (SetValues || WasNew[7])
			In_ExtraKey.SetCustomInputIndex(0);

		In_Trigger.Name = "Shortcut: Trigger";
		In_Trigger.SetCustomInputStrings("Hold Shortcut;Shortcut Toggles On/Off;Always On (No Shortcut)");
		if (SetValues || WasNew[8])
			In_Trigger.SetCustomInputIndex(TRIGGER_HOLD);

		In_Mode.Name = "Move: Other Stops Go To";
		In_Mode.SetCustomInputStrings("Same Price;Same Number Of Ticks (Keep Distance)");
		if (SetValues || WasNew[9])
			In_Mode.SetCustomInputIndex(MODE_SAME_PRICE);

		In_Filter.Name = "Stops: Which Stops Follow";
		In_Filter.SetCustomInputStrings("All On Same Side;Only Same Price As Dragged Stop;Only Within Range Of Dragged Stop");
		if (SetValues || WasNew[10])
			In_Filter.SetCustomInputIndex(FILTER_ALL);

		In_FilterTicks.Name = "Stops: Range In Ticks (for Within Range)";
		if (SetValues || WasNew[11])
			In_FilterTicks.SetInt(8);
		In_FilterTicks.SetIntLimits(0, 1000);

		In_MaxStops.Name = "Stops: Max Stops To Move (0 = All)";
		if (SetValues || WasNew[12])
			In_MaxStops.SetInt(0);
		In_MaxStops.SetIntLimits(0, 100);

		In_Stagger.Name = "Move: Stagger Per Stop In Ticks (+ Wider, - Tighter, 0 = Off)";
		if (SetValues || WasNew[13])
			In_Stagger.SetInt(0);
		In_Stagger.SetIntLimits(-100, 100);

		In_Direction.Name = "Protection: Allowed Direction For Other Stops";
		In_Direction.SetCustomInputStrings("Both;Tighten Only (Never More Risk)");
		if (SetValues || WasNew[14])
			In_Direction.SetCustomInputIndex(DIR_BOTH);

		In_MinDistance.Name = "Protection: Min Distance To Market In Ticks (0 = Off)";
		if (SetValues || WasNew[15])
			In_MinDistance.SetInt(0);
		In_MinDistance.SetIntLimits(0, 1000);

		In_Cooldown.Name = "Move: Cooldown After Move (ms)";
		if (SetValues || WasNew[16])
			In_Cooldown.SetInt(250);
		In_Cooldown.SetIntLimits(0, 5000);

		In_Sound.Name = "Alert: Sound Number On Move (0 = Off)";
		if (SetValues || WasNew[17])
			In_Sound.SetInt(0);
		In_Sound.SetIntLimits(0, 150);

		In_Status.Name = "Status Text: Show";
		In_Status.SetCustomInputStrings("Only For Toggle/Always On;Always;Never");
		if (SetValues || WasNew[18])
			In_Status.SetCustomInputIndex(STATUS_AUTO);

		In_StatusX.Name = "Status Text: Horizontal Position (1 Left - 150 Right)";
		if (SetValues || WasNew[19])
			In_StatusX.SetInt(10);
		In_StatusX.SetIntLimits(1, 150);

		In_StatusY.Name = "Status Text: Vertical Position (1 Bottom - 100 Top)";
		if (SetValues || WasNew[20])
			In_StatusY.SetInt(92);
		In_StatusY.SetIntLimits(1, 100);

		In_FontSize.Name = "Status Text: Font Size";
		if (SetValues || WasNew[21])
			In_FontSize.SetInt(12);
		In_FontSize.SetIntLimits(6, 72);

		In_ColorOn.Name = "Status Text: Color Active";
		if (SetValues || WasNew[22])
			In_ColorOn.SetColor(RGB(0, 200, 0));

		In_ColorOff.Name = "Status Text: Color Inactive";
		if (SetValues || WasNew[23])
			In_ColorOff.SetColor(RGB(140, 140, 140));
	}

	// An input edited here is written to the file; a changed file is applied here.
	// Persistent ints 100.. hold the last known values, 99 = initialized.
	void SyncSettings(SCStudyInterfaceRef sc, __int64 Now)
	{
		int& r_Init = sc.GetPersistentInt(99);
		__int64& r_LastCheck = sc.GetPersistentInt64(10);

		int Own[NUM_SHARED];
		bool Edited = false;
		for (int i = 0; i < NUM_SHARED; ++i)
		{
			Own[i] = ReadInput(sc, SHARED[i]);
			if (r_Init && Own[i] != sc.GetPersistentInt(100 + i))
				Edited = true;
		}

		if (Edited)
		{
			const bool Ok = WriteSettingsFile(Own);
			for (int i = 0; i < NUM_SHARED; ++i)
				sc.GetPersistentInt(100 + i) = Own[i];
			r_LastCheck = Now;
			sc.AddMessageToLog(Ok ? "AltMoveAllStops: settings changed here, now shared with all charts and instances."
				: "AltMoveAllStops: settings file could not be written, other charts keep their settings.", Ok ? 0 : 1);
			return;
		}

		if (r_Init && Now - r_LastCheck < 1000)
			return;
		r_LastCheck = Now;

		int FileValues[NUM_SHARED];
		if (!ReadSettingsFile(FileValues))
		{
			if (!r_Init)
				WriteSettingsFile(Own);
		}
		else
		{
			bool Changed = false;
			for (int i = 0; i < NUM_SHARED; ++i)
			{
				if (FileValues[i] == Own[i])
					continue;
				WriteInput(sc, SHARED[i], FileValues[i]);
				Own[i] = ReadInput(sc, SHARED[i]);
				Changed = true;
			}
			if (Changed)
				sc.AddMessageToLog("AltMoveAllStops: shared settings applied to this chart.", 0);
		}

		for (int i = 0; i < NUM_SHARED; ++i)
			sc.GetPersistentInt(100 + i) = Own[i];
		r_Init = 1;
	}

	struct CurStop { t_InternalOrderIDType ID; int Side; int Type; int Status; double P1; double P2; };
	bool ByID(const CurStop& a, const CurStop& b) { return a.ID < b.ID; }
}

SCSFExport scsf_AltMoveAllStops(SCStudyInterfaceRef sc)
{
	// In:1 .. In:8 keep their meaning from v2.
	SCInputRef In_Enabled     = sc.Input[0];  // In:1
	SCInputRef In_Modifier    = sc.Input[1];  // In:2
	SCInputRef In_KeyWindowMs = sc.Input[2];  // In:3
	SCInputRef In_StopLimit   = sc.Input[3];  // In:4
	SCInputRef In_Log         = sc.Input[4];  // In:5
	SCInputRef In_Debug       = sc.Input[5];  // In:6
	SCInputRef In_Modifier2   = sc.Input[6];  // In:7
	SCInputRef In_ExtraKey    = sc.Input[7];  // In:8
	SCInputRef In_Trigger     = sc.Input[8];  // In:9
	SCInputRef In_Mode        = sc.Input[9];  // In:10
	SCInputRef In_Filter      = sc.Input[10]; // In:11
	SCInputRef In_FilterTicks = sc.Input[11]; // In:12
	SCInputRef In_MaxStops    = sc.Input[12]; // In:13
	SCInputRef In_Stagger     = sc.Input[13]; // In:14
	SCInputRef In_Direction   = sc.Input[14]; // In:15
	SCInputRef In_MinDistance = sc.Input[15]; // In:16
	SCInputRef In_Cooldown    = sc.Input[16]; // In:17
	SCInputRef In_Sound       = sc.Input[17]; // In:18
	SCInputRef In_Status      = sc.Input[18]; // In:19
	SCInputRef In_StatusX     = sc.Input[19]; // In:20
	SCInputRef In_StatusY     = sc.Input[20]; // In:21
	SCInputRef In_FontSize    = sc.Input[21]; // In:22
	SCInputRef In_ColorOn     = sc.Input[22]; // In:23
	SCInputRef In_ColorOff    = sc.Input[23]; // In:24

	if (sc.SetDefaults)
	{
		sc.GraphName = "Alt Move All Stops";
		sc.StudyDescription = "Hold the chosen shortcut (default ALT) while moving one Stop -> the other Stops of the same side follow. Settings are shared between all charts and instances.";
		sc.AutoLoop = 0;
		sc.GraphRegion = 0;
		sc.UpdateAlways = 1;

		sc.SendOrdersToTradeService = 1;
		sc.AllowMultipleEntriesInSameDirection = 1;
		sc.AllowOnlyOneTradePerBar = 0;
		sc.SupportReversals = 0;
		sc.MaximumPositionAllowed = 1000;

		ConfigureInputs(sc, true);
		return;
	}

	sc.DisplayStudyInputValues = 0;   // the long input list would fill the chart header

	// Key 2: v2 used key 1 with a different layout.
	StopMap* Cache = reinterpret_cast<StopMap*>(sc.GetPersistentPointer(2));

	if (sc.LastCallToFunction)
	{
		if (Cache) { delete Cache; sc.SetPersistentPointer(2, NULL); }
		return;
	}

	if (!Cache)
	{
		Cache = new StopMap;
		sc.SetPersistentPointer(2, Cache);
	}

	const __int64 Now = static_cast<__int64>(GetTickCount64());

	if (strcmp(In_ColorOff.Name.GetChars(), "Status Text: Color Inactive") != 0)
	{
		ConfigureInputs(sc, false);
		sc.GetPersistentInt(99) = 0;
	}

	SyncSettings(sc, Now);

	// Shortcut combination
	const int Mod1 = In_Modifier.GetIndex();        // 0 Alt, 1 Ctrl, 2 Shift
	const int Mod2 = static_cast<int>(In_Modifier2.GetIndex()) - 1;   // -1 none
	const int ExtraIdx = In_ExtraKey.GetIndex();
	const int Trigger = In_Trigger.GetIndex();
	SCString Combo = ModName(Mod1);
	if (Mod2 >= 0 && Mod2 != Mod1) { Combo += "+"; Combo += ModName(Mod2); }
	if (ExtraIdx > 0) { Combo += "+"; Combo += ExtraName(ExtraIdx); }

	SCString NewName;
	if (Trigger == TRIGGER_ALWAYS)
		NewName = "Move All Stops (Always On)";
	else
		NewName.Format("%s Move All Stops", Combo.GetChars());
	if (strcmp(sc.GraphName.GetChars(), NewName.GetChars()) != 0)
		sc.GraphName = NewName;

	// Real orders when live, sim orders when trade simulation is on
	sc.SendOrdersToTradeService = !sc.GlobalTradeSimulationIsOn;

	__int64& LastKeyDownMs = sc.GetPersistentInt64(1);
	__int64& CooldownUntil = sc.GetPersistentInt64(2);
	__int64& LastDbgKeyLog = sc.GetPersistentInt64(3);
	int& LastStopCount = sc.GetPersistentInt(1);

	const bool Debug = In_Debug.GetYesNo() != 0;
	const bool Foreground = ThisInstanceIsForeground();

	bool KeyDownNow = IsDown(ModVK(Mod1));
	if (KeyDownNow && Mod2 >= 0 && Mod2 != Mod1)
		KeyDownNow = IsDown(ModVK(Mod2));
	if (KeyDownNow && ExtraIdx > 0)
		KeyDownNow = IsDown(ExtraVK(ExtraIdx));
	if (KeyDownNow)
	{
		if (Debug && Now - LastKeyDownMs > 1500 && Now - LastDbgKeyLog > 1500)
		{
			SCString Msg;
			Msg.Format("AltMoveAllStops[DBG]: shortcut %s detected", Combo.GetChars());
			sc.AddMessageToLog(Msg, 0);
			LastDbgKeyLog = Now;
		}
		LastKeyDownMs = Now;
	}

	// The toggle is shared by all charts of this instance that use the same shortcut. It starts off.
	const int ComboID = Mod1 + 10 * (Mod2 + 1) + 100 * ExtraIdx;
	if (Trigger == TRIGGER_TOGGLE)
	{
		bool& WasDown = g_ToggleKeyWasDown[ComboID];
		if (KeyDownNow && !WasDown && Foreground)
			g_ToggleOn[ComboID] = !g_ToggleOn[ComboID];
		WasDown = KeyDownNow;
	}

	bool Active = false;
	if (Trigger == TRIGGER_HOLD)
		Active = LastKeyDownMs != 0 && (Now - LastKeyDownMs) <= In_KeyWindowMs.GetInt();
	else if (Trigger == TRIGGER_TOGGLE)
		Active = g_ToggleOn[ComboID];
	else
		Active = true;
	Active = Active && In_Enabled.GetYesNo();

	// Status text
	{
		int& r_Line = sc.GetPersistentInt(2);
		int& r_StatusKey = sc.GetPersistentInt(3);
		const int StatusMode = In_Status.GetIndex();
		const bool Show = StatusMode == STATUS_ALWAYS || (StatusMode == STATUS_AUTO && Trigger != TRIGGER_HOLD);
		if (!Show)
		{
			if (r_Line != 0)
			{
				sc.DeleteACSChartDrawing(sc.ChartNumber, TOOL_DELETE_CHARTDRAWING, r_Line);
				r_Line = 0;
			}
			r_StatusKey = 0;
		}
		else
		{
			const int Key = 1 + (Active ? 1 : 0) + 2 * (((In_StatusX.GetInt() * 101 + In_StatusY.GetInt()) * 73 + In_FontSize.GetInt()) * 5 + Trigger)
				+ 7 * static_cast<int>((In_ColorOn.GetColor() ^ (In_ColorOff.GetColor() * 3)) & 0xFFFFFF) + 100003 * ComboID;
			if (Key != r_StatusKey || sc.IsFullRecalculation)
			{
				r_StatusKey = Key;
				s_UseTool Tool;
				Tool.Clear();
				Tool.ChartNumber = sc.ChartNumber;
				Tool.DrawingType = DRAWING_TEXT;
				Tool.Region = sc.GraphRegion;
				if (r_Line != 0)
					Tool.LineNumber = r_Line;
				Tool.UseRelativeVerticalValues = 1;
				Tool.BeginDateTime = In_StatusX.GetInt();
				Tool.BeginValue = static_cast<float>(In_StatusY.GetInt());
				Tool.Color = Active ? In_ColorOn.GetColor() : In_ColorOff.GetColor();
				Tool.FontSize = In_FontSize.GetInt();
				Tool.FontBold = 1;
				Tool.TransparentLabelBackground = 1;
				Tool.AddMethod = UTAM_ADD_OR_ADJUST;
				if (Trigger == TRIGGER_ALWAYS)
					Tool.Text.Format("SL SYNC %s", Active ? "ON" : "OFF");
				else
					Tool.Text.Format("SL SYNC %s (%s)", Active ? "ON" : "OFF", Combo.GetChars());
				if (sc.UseTool(Tool))
					r_Line = Tool.LineNumber;
			}
		}
	}

	const bool IncludeStopLimit = In_StopLimit.GetYesNo() != 0;
	const double Tick = sc.TickSize;
	if (Tick <= 0)
		return;
	const double HalfTick = Tick * 0.5;

	// 1) Collect current working stops
	std::vector<CurStop> Stops;
	s_SCTradeOrder Order;
	int Index = 0;
	while (sc.GetOrderByIndex(Index, Order) != SCTRADING_ORDER_ERROR)
	{
		++Index;
		if (!IsWorkingOrderStatus(Order.OrderStatusCode))
			continue;
		if (!IsStopType(Order.OrderTypeAsInt, IncludeStopLimit))
			continue;

		CurStop s;
		s.ID = Order.InternalOrderID;
		s.Side = static_cast<int>(Order.BuySell);
		s.Type = Order.OrderTypeAsInt;
		s.Status = static_cast<int>(Order.OrderStatusCode);
		s.P1 = Order.Price1;
		s.P2 = Order.Price2;
		Stops.push_back(s);
	}
	std::sort(Stops.begin(), Stops.end(), ByID);

	if (Debug && static_cast<int>(Stops.size()) != LastStopCount)
	{
		SCString Msg;
		Msg.Format("AltMoveAllStops[DBG]: %d working stop(s) (Sim=%d)", static_cast<int>(Stops.size()), static_cast<int>(sc.GlobalTradeSimulationIsOn));
		sc.AddMessageToLog(Msg, 0);
	}
	LastStopCount = static_cast<int>(Stops.size());

	// Drop cache entries for orders that are gone
	for (StopMap::iterator it = Cache->begin(); it != Cache->end(); )
	{
		bool Found = false;
		for (size_t i = 0; i < Stops.size(); ++i)
			if (Stops[i].ID == it->first) { Found = true; break; }
		if (!Found) it = Cache->erase(it); else ++it;
	}

	// 2) Find stops the user moved (ignore the ones we are syncing ourselves)
	std::vector<size_t> Moved;
	for (size_t i = 0; i < Stops.size(); ++i)
	{
		StopMap::iterator it = Cache->find(Stops[i].ID);
		if (it == Cache->end())
			continue; // new order, cached below

		StopCache& C = it->second;
		if (C.SyncUntil != 0)
		{
			if (fabs(Stops[i].P1 - C.SyncTarget) < HalfTick || Now > C.SyncUntil)
				C.SyncUntil = 0; // sync done or expired -> accept current price silently
			continue;
		}

		if (fabs(Stops[i].P1 - C.Price) >= HalfTick)
			Moved.push_back(i);
	}

	bool LeaderRecentlySynced = false;
	bool LeaderAlreadyHandled = false;
	if (Moved.size() == 1)
	{
		const CurStop& L = Stops[Moved[0]];
		std::map<t_InternalOrderIDType, __int64>::iterator g = g_SyncedAt.find(L.ID);
		LeaderRecentlySynced = (g != g_SyncedAt.end() && Now - g->second < 3000);
		// Another chart in this instance already processed this drag (must not add the distance twice)
		std::map<t_InternalOrderIDType, Handled>::iterator h = g_LeaderHandled.find(L.ID);
		LeaderAlreadyHandled = (h != g_LeaderHandled.end() && Now - h->second.Time < 5000 && fabs(h->second.Price - L.P1) < HalfTick);
	}

	if (Debug && !Moved.empty())
	{
		SCString Msg;
		Msg.Format("AltMoveAllStops[DBG]: stop moved: moved=%d active=%d cooldown=%d recentlySynced=%d handled=%d foreground=%d",
			static_cast<int>(Moved.size()), static_cast<int>(Active), static_cast<int>(Now < CooldownUntil),
			static_cast<int>(LeaderRecentlySynced), static_cast<int>(LeaderAlreadyHandled), static_cast<int>(Foreground));
		sc.AddMessageToLog(Msg, 0);
	}

	if (Active && Now >= CooldownUntil && Moved.size() == 1 && !LeaderRecentlySynced && !LeaderAlreadyHandled && Foreground)
	{
		const CurStop Leader = Stops[Moved[0]];
		const double LeaderOld = (*Cache)[Leader.ID].Price;
		const double Delta = Leader.P1 - LeaderOld;
		const double Wider = (Leader.Side == static_cast<int>(BSE_SELL)) ? -1.0 : 1.0;  // direction of more risk
		const int Mode = In_Mode.GetIndex();
		const int Filter = In_Filter.GetIndex();
		const int Stagger = In_Stagger.GetInt();
		const int MaxStops = In_MaxStops.GetInt();
		const int MinDistance = In_MinDistance.GetInt();
		int Count = 0, Blocked = 0, Position = 0;

		Handled H;
		H.Price = Leader.P1;
		H.Time = Now;
		g_LeaderHandled[Leader.ID] = H;

		for (size_t i = 0; i < Stops.size(); ++i)
		{
			const CurStop& S = Stops[i];
			if (S.ID == Leader.ID || S.Side != Leader.Side || S.Status == SCT_OSC_PENDINGCANCEL)
				continue;

			// Price the stop is at, or on its way to
			const StopCache& Known = (*Cache)[S.ID];
			const double Base = (Known.SyncUntil != 0) ? Known.SyncTarget : S.P1;

			if (Filter == FILTER_SAME_LEVEL && fabs(Base - LeaderOld) >= HalfTick)
				continue;
			if (Filter == FILTER_WITHIN_RANGE && fabs(Base - LeaderOld) > In_FilterTicks.GetInt() * Tick + HalfTick)
				continue;

			++Position;
			if (MaxStops > 0 && Position > MaxStops)
				break;

			double Target = (Mode == MODE_KEEP_DISTANCE) ? Base + Delta : Leader.P1;
			if (Mode == MODE_SAME_PRICE)
				Target += Wider * Stagger * Position * Tick;
			Target = sc.RoundToTickSize(Target, Tick);

			if (fabs(S.P1 - Target) < HalfTick)
				continue;

			if (In_Direction.GetIndex() == DIR_TIGHTEN_ONLY && (Target - Base) * Wider > HalfTick)
			{
				++Blocked;
				continue;
			}

			// Never push another stop into the market. A plain same-price move is as valid as the dragged stop.
			if (MinDistance > 0 || Mode != MODE_SAME_PRICE || Stagger != 0)
			{
				const double Market = (Leader.Side == static_cast<int>(BSE_SELL)) ? sc.Bid : sc.Ask;
				const double Need = (std::max)(1, MinDistance) * Tick - HalfTick;
				if (Market > 0 && (Target - Market) * Wider < Need)
				{
					++Blocked;
					continue;
				}
			}

			std::map<t_InternalOrderIDType, __int64>::iterator g = g_SyncedAt.find(S.ID);
			if (g != g_SyncedAt.end() && Now - g->second < (std::min)(1500, In_Cooldown.GetInt()))
				continue;

			s_SCNewOrder Mod;
			Mod.InternalOrderID = S.ID;
			Mod.Price1 = Target;
			if (S.Type == SCT_ORDERTYPE_STOP_LIMIT || S.Type == SCT_ORDERTYPE_STOP_LIMIT_CLIENT_SIDE)
				Mod.Price2 = S.P2 + (Target - S.P1); // keep stop-limit offset

			const int Result = static_cast<int>(sc.ModifyOrder(Mod));
			if (Result > 0)
			{
				StopCache& C = (*Cache)[S.ID];
				C.SyncTarget = Target;
				C.SyncUntil = Now + 3000;
				g_SyncedAt[S.ID] = Now;
				++Count;
			}
			else if (In_Log.GetYesNo())
			{
				SCString Msg;
				Msg.Format("AltMoveAllStops: ModifyOrder failed (code %d). Auto Trading Enabled (Global + Chart)?", Result);
				sc.AddMessageToLog(Msg, 1);
			}
		}

		CooldownUntil = Now + In_Cooldown.GetInt();

		if ((Count > 0 || Blocked > 0) && In_Log.GetYesNo())
		{
			SCString Msg;
			Msg.Format("AltMoveAllStops: dragged stop to %s, moved %d other stop(s), %d blocked by protection",
				sc.FormatGraphValue(Leader.P1, sc.BaseGraphValueFormat).GetChars(), Count, Blocked);
			sc.AddMessageToLog(Msg, 0);
		}
		if (Count > 0 && In_Sound.GetInt() > 0)
			sc.PlaySound(In_Sound.GetInt());
	}

	// 3) Update cache with current prices (not for orders mid-sync)
	for (size_t i = 0; i < Stops.size(); ++i)
	{
		StopCache& C = (*Cache)[Stops[i].ID];
		if (C.SyncUntil == 0)
			C.Price = Stops[i].P1;
	}
}
