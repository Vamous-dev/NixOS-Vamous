// SLTicksShortcut.cpp  --  Sierra Chart ACSIL Study  (v2, 09.11.2026) -- Anzeigename seit 22.12.2026: "Trading Config Switcher"
//
// Alt + Zahl (Hauptreihe, NICHT Numpad) setzt die Stop-Groesse in Ticks fuer den NAECHSTEN Einstieg.
// Alt + 0 = sofort zurueck auf den Trade-Window-Stop.
// Nach dem Einstieg (Position flat -> offen) wird der urspruengliche Trade-Window-Stop
// automatisch wiederhergestellt. Quantity, Targets und alle anderen Einstellungen bleiben unveraendert.
//
// Funktioniert auch mit geladenen Trade-Window-Configs: Die Study liest bei jedem Tastendruck die
// AKTUELLE Konfiguration (sc.GetAttachedOrders) und aendert nur den Stop-Offset. Wird waehrend eines
// aktiven Overrides eine andere Config geladen, wird der Override auf die neue Config uebertragen.
//
// Doku-Grundlage (sierrachart.com):
//   sc.ReceiveKeyboardKeyEvents  -> Study wird bei jedem Tastendruck aufgerufen
//   sc.KeyboardKeyEventCode      -> Windows Virtual Key Code ('0'..'9' Hauptreihe = 0x30..0x39, Numpad = 0x60..0x69)
//   sc.SupportKeyboardModifierStates + sc.IsKeyPressed_Alt/_Control/_Shift
//   WICHTIG laut Doku: Tastenkombinationen, die unter Global Settings >> Customize Keyboard Shortcuts
//   bereits einem Befehl zugewiesen sind, kann ACSIL nicht erkennen. Alt+1..Alt+0 dort also NICHT belegen
//   (oder nur den Custom-Study-Control-Bar-Buttons dieser Study zuweisen, siehe Input "Button Number").
//   sc.GetAttachedOrders / sc.SetAttachedOrders -> Attached Orders des Trade Windows dieses Charts lesen/setzen.
//   Offsets sind Preiswerte (Ticks * sc.TickSize).

#include "sierrachart.h"
#include <cmath>
#include <string>

SCDLLName("Trading Config Switcher")

static const int NUM_DIGITS = 9;                                        // Taste 1..9
static const int NUM_GROUPS = s_ACSNewOrder::NUM_ATTACHED_ORDERS + 1;   // 8 OCO-Gruppen + "All"

// Persistente Slots
static const int P_ARMED       = 1;
static const int P_ARMED_TICKS = 2;
static const int P_PREV_OPEN   = 3;
static const int P_BTN_TEXT    = 4;
static const int P_TEXT_LINE   = 5;
static const int P_SHOWN_STATE = 6;
static const int P_ORIG_BASE   = 10;   // double 10..18
static const int P_ARM_TIME    = 30;
static const int P_RESTORE_AT  = 31;
static const int P_CFG_HASH    = 40;   // int64

static void ParseTickList(const SCString& Text, int* OutTicks)
{
	for (int i = 0; i < NUM_DIGITS; ++i)
		OutTicks[i] = i + 1;

	const std::string s = Text.GetChars();
	int Index = 0;
	size_t Pos = 0;
	while (Pos < s.size() && Index < NUM_DIGITS)
	{
		while (Pos < s.size() && !(s[Pos] >= '0' && s[Pos] <= '9'))
			++Pos;
		if (Pos >= s.size())
			break;
		int Value = 0;
		while (Pos < s.size() && s[Pos] >= '0' && s[Pos] <= '9')
			Value = Value * 10 + (s[Pos++] - '0');
		if (Value > 0)
			OutTicks[Index++] = Value;
	}
}

static int64_t HashText(const char* Text)
{
	uint64_t h = 1469598103934665603ULL;
	for (const char* p = Text; p && *p; ++p)
	{
		h ^= static_cast<unsigned char>(*p);
		h *= 1099511628211ULL;
	}
	return static_cast<int64_t>(h & 0x7FFFFFFFFFFFFFFFULL);
}

SCSFExport scsf_SLTicksShortcut(SCStudyInterfaceRef sc)
{
	SCInputRef In_Modifier     = sc.Input[0];
	SCInputRef In_TickList     = sc.Input[1];
	SCInputRef In_RestoreDelay = sc.Input[2];
	SCInputRef In_TimeoutSec   = sc.Input[3];
	SCInputRef In_FirstButton  = sc.Input[4];
	SCInputRef In_ShowOnChart  = sc.Input[5];
	SCInputRef In_LogMode      = sc.Input[6];

	if (sc.SetDefaults)
	{
		sc.GraphName = "Trading Config Switcher";
		sc.StudyDescription = "Alt+Zahl (Hauptreihe) = Stop in Ticks fuer den naechsten Einstieg, Alt+0 = Reset. Danach automatisch zurueck auf den Trade-Window-Stop. Quantity und Targets bleiben.";
		sc.AutoLoop = 0;
		sc.GraphRegion = 0;
		sc.UpdateAlways = 1;
		sc.ReceiveKeyboardKeyEvents = 1;
		sc.SupportKeyboardModifierStates = 1;

		In_Modifier.Name = "Modifier Key";
		In_Modifier.SetCustomInputStrings("Alt;Ctrl;Shift;Ctrl+Alt");
		In_Modifier.SetCustomInputIndex(0);

		In_TickList.Name = "SL Ticks for Keys 1-9 (comma separated)";
		In_TickList.SetString("1,2,3,4,5,6,7,8,9");

		In_RestoreDelay.Name = "Restore Delay After Entry Fill (ms)";
		In_RestoreDelay.SetInt(1500);
		In_RestoreDelay.SetIntLimits(0, 60000);

		In_TimeoutSec.Name = "Auto Reset After Seconds Without Entry (0 = never)";
		In_TimeoutSec.SetInt(120);
		In_TimeoutSec.SetIntLimits(0, 86400);

		In_FirstButton.Name = "Optional: First Custom Study Control Bar Button (10 Buttons, 0 = off)";
		In_FirstButton.SetInt(0);
		In_FirstButton.SetIntLimits(0, 141);

		In_ShowOnChart.Name = "Show Override Text On Chart";
		In_ShowOnChart.SetYesNo(1);

		In_LogMode.Name = "Message Log";
		In_LogMode.SetCustomInputStrings("Off;Normal;Diagnose (every key press)");
		In_LogMode.SetCustomInputIndex(1);

		return;
	}

	// Laut Doku jederzeit setzbar; auch ausserhalb SetDefaults setzen, falls die Study vorher ohne lief
	sc.ReceiveKeyboardKeyEvents = 1;
	sc.SupportKeyboardModifierStates = 1;

	int&     r_Armed      = sc.GetPersistentInt(P_ARMED);
	int&     r_ArmedTicks = sc.GetPersistentInt(P_ARMED_TICKS);
	int&     r_PrevOpen   = sc.GetPersistentInt(P_PREV_OPEN);
	int&     r_BtnText    = sc.GetPersistentInt(P_BTN_TEXT);
	int&     r_TextLine   = sc.GetPersistentInt(P_TEXT_LINE);
	int&     r_ShownState = sc.GetPersistentInt(P_SHOWN_STATE);
	double&  r_ArmTime    = sc.GetPersistentDouble(P_ARM_TIME);
	double&  r_RestoreAt  = sc.GetPersistentDouble(P_RESTORE_AT);
	int64_t& r_CfgHash    = sc.GetPersistentInt64(P_CFG_HASH);

	const int  LogMode     = In_LogMode.GetIndex();   // 0 off, 1 normal, 2 diagnose
	const int  FirstButton = In_FirstButton.GetInt();
	const double Now       = sc.CurrentSystemDateTime.GetAsDouble();

	int Ticks[NUM_DIGITS];
	ParseTickList(In_TickList.GetString(), Ticks);

	auto LogMsg = [&](const SCString& Msg, int MinMode)
	{
		if (LogMode >= MinMode)
			sc.AddMessageToLog(Msg, 0);
	};

	// ---- Stop-Offsets des Trade Windows mit Override ueberschreiben -------------------------
	// TakeOriginals = true: aktuelle Trade-Window-Stops als "Original" merken (erstes Arming / neue Config)
	auto ApplyOverride = [&](int NewTicks, bool TakeOriginals) -> bool
	{
		s_ACSNewOrder Cfg;
		sc.GetAttachedOrders(Cfg);

		if (TakeOriginals)
		{
			for (int g = 0; g < NUM_GROUPS; ++g)
				sc.GetPersistentDouble(P_ORIG_BASE + g) = Cfg.AttachedOrders[g].StopOffset;
		}

		int Changed = 0;
		for (int g = 0; g < NUM_GROUPS; ++g)
		{
			const double Orig = sc.GetPersistentDouble(P_ORIG_BASE + g);
			if (Orig != 0.0)
			{
				const double NewOffset = NewTicks * sc.TickSize;
				Cfg.AttachedOrders[g].StopOffset = (Orig < 0.0) ? -NewOffset : NewOffset;
				++Changed;
			}
		}

		if (Changed == 0)
		{
			SCString Msg;
			Msg.Format("Trading Config Switcher: Kein Stop-Offset im Trade Window gefunden (Use Attached Orders an? Stop als Offset definiert?). Nichts geaendert.");
			sc.AddMessageToLog(Msg, 1);
			return false;
		}

		sc.SetAttachedOrders(Cfg);

		SCString Msg;
		Msg.Format("Trading Config Switcher: Stop = %d Ticks fuer den naechsten Einstieg (%d Stop-Gruppe(n)).", NewTicks, Changed);
		LogMsg(Msg, 1);
		return true;
	};

	auto RestoreOriginal = [&](const char* Reason)
	{
		if (r_Armed == 0)
			return;

		s_ACSNewOrder Cfg;
		sc.GetAttachedOrders(Cfg);
		for (int g = 0; g < NUM_GROUPS; ++g)
		{
			const double Orig = sc.GetPersistentDouble(P_ORIG_BASE + g);
			if (Orig != 0.0)
				Cfg.AttachedOrders[g].StopOffset = Orig;
		}
		sc.SetAttachedOrders(Cfg);

		r_Armed = 0;
		r_ArmedTicks = 0;
		r_RestoreAt = 0.0;

		SCString Msg;
		Msg.Format("Trading Config Switcher: Stop zurueck auf Trade-Window-Wert (%s).", Reason);
		LogMsg(Msg, 1);
	};

	auto HandleDigit = [&](int Digit, const char* Source)
	{
		if (Digit == 0)
		{
			RestoreOriginal(Source);
			return;
		}
		const int NewTicks = Ticks[Digit - 1];
		if (ApplyOverride(NewTicks, r_Armed == 0))
		{
			r_Armed = 1;
			r_ArmedTicks = NewTicks;
			r_ArmTime = Now;
			r_RestoreAt = 0.0;
		}
	};

	if (sc.LastCallToFunction)
	{
		RestoreOriginal("Study entfernt");
		if (r_TextLine != 0)
			sc.DeleteACSChartDrawing(sc.ChartNumber, TOOL_DELETE_CHARTDRAWING, r_TextLine);
		return;
	}

	// ---- 1) Tastatur: Modifier + Ziffer der Hauptreihe ----------------------------------------
	if (sc.KeyboardKeyEventCode != 0 || sc.CharacterEventCode != 0)
	{
		const int VK = sc.KeyboardKeyEventCode;
		const int CH = sc.CharacterEventCode;
		const bool Alt   = sc.IsKeyPressed_Alt != 0;
		const bool Ctrl  = sc.IsKeyPressed_Control != 0;
		const bool Shift = sc.IsKeyPressed_Shift != 0;

		if (LogMode >= 2)
		{
			SCString D;
			D.Format("Trading Config Switcher [Diagnose]: KeyCode=%d Char=%d Alt=%d Ctrl=%d Shift=%d", VK, CH, (int)Alt, (int)Ctrl, (int)Shift);
			sc.AddMessageToLog(D, 0);
		}

		int Digit = -1;
		if (VK >= 0x30 && VK <= 0x39)          // Hauptreihe '0'..'9' (Numpad 0x60..0x69 wird ignoriert)
			Digit = VK - 0x30;
		else if (VK == 0 && CH >= '0' && CH <= '9')
			Digit = CH - '0';

		bool ModifierOK = false;
		switch (In_Modifier.GetIndex())
		{
			case 0: ModifierOK = Alt && !Ctrl;          break;   // Alt
			case 1: ModifierOK = Ctrl && !Alt;          break;   // Ctrl
			case 2: ModifierOK = Shift && !Ctrl && !Alt; break;  // Shift
			case 3: ModifierOK = Ctrl && Alt;           break;   // Ctrl+Alt
		}

		if (Digit >= 0 && ModifierOK)
			HandleDigit(Digit, "Taste");
	}

	// ---- 2) Optional: Custom Study Control Bar Buttons (falls Alt+Zahl dort zugewiesen ist) ----
	if (FirstButton > 0)
	{
		const int LastButton = FirstButton + NUM_DIGITS;   // +9 = Reset
		if (sc.IsFullRecalculation || r_BtnText == 0)
		{
			for (int k = 0; k < NUM_DIGITS; ++k)
			{
				SCString T;
				T.Format("SL%d", Ticks[k]);
				sc.SetCustomStudyControlBarButtonText(FirstButton + k, T.GetChars());
			}
			sc.SetCustomStudyControlBarButtonText(LastButton, "SL Std");
			r_BtnText = 1;
		}

		const int Event = sc.MenuEventID;
		if (Event >= FirstButton && Event <= LastButton && sc.PointerEventType == SC_ACS_BUTTON_ON)
		{
			sc.SetCustomStudyControlBarButtonEnable(Event, 0);
			const int k = Event - FirstButton;                  // 0..8 = SL, 9 = Reset
			HandleDigit(k == NUM_DIGITS ? 0 : k + 1, "Button");
		}
	}

	// ---- 3) Andere Trade-Window-Config geladen? Override uebertragen --------------------------
	const int64_t CfgHash = HashText(sc.TradeWindowConfigFileName.GetChars());
	if (CfgHash != r_CfgHash)
	{
		if (r_Armed != 0 && r_CfgHash != 0)
		{
			SCString Msg;
			Msg.Format("Trading Config Switcher: Trade-Window-Config '%s' geladen, Override %d Ticks wird uebernommen.",
				sc.TradeWindowConfigFileName.GetChars(), r_ArmedTicks);
			LogMsg(Msg, 1);
			ApplyOverride(r_ArmedTicks, true);   // neue Config-Stops werden die neuen "Originale"
		}
		r_CfgHash = CfgHash;
	}

	// ---- 4) Einstieg erkannt (flat -> offen) => Restore planen ------------------------------
	s_ACSPositionData Position;
	sc.GetTradePosition(Position);
	const int IsOpen = (std::fabs(Position.PositionQuantity) > 0.5) ? 1 : 0;
	const double OneMs = 1.0 / (86400.0 * 1000.0);

	if (r_Armed != 0 && r_PrevOpen == 0 && IsOpen == 1 && r_RestoreAt == 0.0)
		r_RestoreAt = Now + In_RestoreDelay.GetInt() * OneMs;

	if (r_Armed != 0 && r_RestoreAt != 0.0 && Now >= r_RestoreAt)
		RestoreOriginal("Einstieg gefuellt");

	if (r_Armed != 0 && r_RestoreAt == 0.0 && IsOpen == 0 && In_TimeoutSec.GetInt() > 0
		&& (Now - r_ArmTime) * 86400.0 >= In_TimeoutSec.GetInt())
		RestoreOriginal("Timeout ohne Einstieg");

	r_PrevOpen = IsOpen;

	// ---- 5) Anzeige im Chart -----------------------------------------------------------------
	const int WantedState = (r_Armed != 0 && In_ShowOnChart.GetYesNo()) ? r_ArmedTicks : 0;
	if (WantedState != r_ShownState)
	{
		if (WantedState == 0)
		{
			if (r_TextLine != 0)
				sc.DeleteACSChartDrawing(sc.ChartNumber, TOOL_DELETE_CHARTDRAWING, r_TextLine);
			r_TextLine = 0;
		}
		else
		{
			s_UseTool Tool;
			Tool.ChartNumber = sc.ChartNumber;
			Tool.DrawingType = DRAWING_STATIONARY_TEXT;
			if (r_TextLine != 0)
				Tool.LineNumber = r_TextLine;
			Tool.Region = 0;
			Tool.UseRelativeVerticalValues = 1;
			Tool.BeginDateTime = 2;     // % von links
			Tool.BeginValue = 92;       // % von unten
			Tool.Color = RGB(255, 255, 255);
			Tool.FontBackColor = RGB(200, 0, 0);
			Tool.TransparentLabelBackground = 0;
			Tool.FontSize = 12;
			Tool.FontBold = 1;
			SCString T;
			T.Format(" NEXT SL: %d Ticks ", WantedState);
			Tool.Text = T;
			Tool.AddMethod = UTAM_ADD_OR_ADJUST;
			sc.UseTool(Tool);
			r_TextLine = Tool.LineNumber;
		}
		r_ShownState = WantedState;
	}

}
