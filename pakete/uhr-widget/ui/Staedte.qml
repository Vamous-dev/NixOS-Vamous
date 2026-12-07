// Städte-Liste für die Uhr: Name, deutsche Schreibweise → Zeitzone.
// Mit dem Plus-Knopf sucht man hier. Wer eine Stadt nicht findet, kann auch
// die Kennung selbst tippen (z. B. "Asia/Kathmandu").
import QtQuick

QtObject {
    readonly property var liste: [
        ["Berlin", "Europe/Berlin"], ["London", "Europe/London"], ["Dublin", "Europe/Dublin"],
        ["Lissabon", "Europe/Lisbon"], ["Madrid", "Europe/Madrid"], ["Paris", "Europe/Paris"],
        ["Zürich", "Europe/Zurich"], ["Wien", "Europe/Vienna"], ["Rom", "Europe/Rome"],
        ["Amsterdam", "Europe/Amsterdam"], ["Stockholm", "Europe/Stockholm"], ["Warschau", "Europe/Warsaw"],
        ["Athen", "Europe/Athens"], ["Kiew", "Europe/Kyiv"], ["Istanbul", "Europe/Istanbul"],
        ["Moskau", "Europe/Moscow"], ["Reykjavik", "Atlantic/Reykjavik"],
        ["Dubai", "Asia/Dubai"], ["Abu Dhabi", "Asia/Dubai"], ["Riad", "Asia/Riyadh"], ["Doha", "Asia/Qatar"],
        ["Tel Aviv", "Asia/Jerusalem"], ["Kairo", "Africa/Cairo"], ["Johannesburg", "Africa/Johannesburg"],
        ["Lagos", "Africa/Lagos"], ["Nairobi", "Africa/Nairobi"],
        ["Mumbai", "Asia/Kolkata"], ["Neu-Delhi", "Asia/Kolkata"], ["Karatschi", "Asia/Karachi"],
        ["Bangkok", "Asia/Bangkok"], ["Jakarta", "Asia/Jakarta"], ["Singapur", "Asia/Singapore"],
        ["Hongkong", "Asia/Hong_Kong"], ["Shanghai", "Asia/Shanghai"], ["Peking", "Asia/Shanghai"],
        ["Taipeh", "Asia/Taipei"], ["Seoul", "Asia/Seoul"], ["Tokio", "Asia/Tokyo"],
        ["Sydney", "Australia/Sydney"], ["Melbourne", "Australia/Melbourne"], ["Perth", "Australia/Perth"],
        ["Auckland", "Pacific/Auckland"], ["Honolulu", "Pacific/Honolulu"], ["Anchorage", "America/Anchorage"],
        ["Los Angeles", "America/Los_Angeles"], ["San Francisco", "America/Los_Angeles"], ["Vancouver", "America/Vancouver"],
        ["Denver", "America/Denver"], ["Phoenix", "America/Phoenix"], ["Chicago", "America/Chicago"],
        ["Mexiko-Stadt", "America/Mexico_City"], ["Panama", "America/Panama"], ["Bogotá", "America/Bogota"],
        ["Lima", "America/Lima"], ["New York", "America/New_York"], ["Miami", "America/New_York"],
        ["Toronto", "America/Toronto"], ["Caracas", "America/Caracas"], ["Santiago", "America/Santiago"],
        ["Buenos Aires", "America/Argentina/Buenos_Aires"], ["São Paulo", "America/Sao_Paulo"],
        ["UTC (Weltzeit)", "UTC"]
    ]
    // Anzeigename zu einer Zeitzone
    function name(zone) {
        for (var i = 0; i < liste.length; i++) if (liste[i][1] === zone) return liste[i][0];
        var teile = zone.split("/");
        return teile[teile.length - 1].replace(/_/g, " ");
    }
    // Treffer für die Suche (höchstens 6)
    function suchen(text) {
        text = text.trim().toLowerCase();
        if (text === "") return [];
        var r = [];
        for (var i = 0; i < liste.length && r.length < 6; i++)
            if (liste[i][0].toLowerCase().indexOf(text) >= 0 || liste[i][1].toLowerCase().indexOf(text) >= 0)
                r.push({ name: liste[i][0], zone: liste[i][1] });
        if (r.length === 0 && text.indexOf("/") > 0) r.push({ name: name(text), zone: text.split("/").map(function (t) { return t.charAt(0).toUpperCase() + t.slice(1); }).join("/") });
        return r;
    }
}
