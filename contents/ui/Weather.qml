pragma Singleton

import QtQuick
import org.kde.plasma.plasma5support as P5Support
import "."

// wttr.in con xhr en vez de curl, sin salir a un proceso para bajar el json
//
// where: the Weather city typed in the settings; else the place picked in
// Plasma's Weather Report widget (read from its config); else wttr.in's
// guess from the IP. a widget on BBC (bbcukmet) is read from BBC itself,
// the hourly forecast for its place, and not as the widget shows it: the
// widget's "now" is BBC's nearest station, which for Jakarta is Christmas
// Island, ~500 km away (26° on a 33° afternoon). a widget on another
// provider only gives its place's name, to wttr.in
QtObject {
    id: root

    property string temp: "--"
    property string desc: ""
    property string code: ""
    property string city: ""
    property bool ready: false
    // between sunrise and sunset at the last reading, from wttr.in's
    // astronomy or BBC's. compared with this machine's clock, so it's right
    // for the place the computer is in, not for a place in another time zone
    property bool day: true

    // BBC's weather types (the Met Office's 0–30) as wttr.in's codes, so
    // both share Icons.weather. BBC's night types (0, 2, 9…) mean the same
    // as their day twins: day decides sun or moon
    readonly property var bbcCodes: ["113", "113", "116", "116", "143", "143", "248", "119", "122", "353", "353", "266", "296", "356", "356", "308", "362", "362", "317", "374", "374", "350", "368", "368", "326", "371", "371", "338", "389", "389", "200"]

    // every Weather Report widget's [WeatherStation] group, "--" before each
    readonly property string widgetCmd: "awk 'index($0, \"[WeatherStation]\") { print \"--\"; f = 1; next } substr($0, 1, 1) == \"[\" { f = 0 } f' \"${XDG_CONFIG_HOME:-$HOME/.config}/plasma-org.kde.plasma.desktop-appletsrc\""

    readonly property string icon: root.iconFor(root.code, root.desc, root.day)

    function iconFor(code, desc, day) {
        if (code === "")
            return "";
        if (!day && Icons.weatherNight[code])
            return Icons.weatherNight[code];
        if (Icons.weather[code])
            return Icons.weather[code];
        // a code outside the standard 48 (wttr.in sent 149, "Smoky haze"):
        // guess from the description, first match wins
        const guesses = [[/thunder/i, "thunderstorm"], [/snow|blizzard/i, "weather_snowy"], [/sleet|ice|freezing/i, "weather_mix"], [/rain|drizzle|shower|precip/i, "rainy"], [/fog/i, "foggy"], [/mist|haze|smok|dust|sand/i, "mist"], [/overcast|cloud/i, "cloud"], [/sun|clear/i, day ? "sunny" : "clear_night"]];
        for (const g of guesses) {
            if (g[0].test(desc))
                return g[1];
        }
        return "cloud";
    }

    // "05:25 AM" (wttr.in) or "17:50" (BBC) → minutes after midnight; NaN
    // for anything else ("No sunrise")
    function minutesOf(text) {
        const m = /^(\d{1,2}):(\d{2})\s*(AM|PM)?$/i.exec(String(text).trim());
        if (!m)
            return NaN;
        const h = m[3] ? Number(m[1]) % 12 + (m[3].toUpperCase() === "PM" ? 12 : 0) : Number(m[1]);
        return h * 60 + Number(m[2]);
    }

    function isDay(sunrise, sunset) {
        const rise = root.minutesOf(sunrise);
        const set = root.minutesOf(sunset);
        if (isNaN(rise) || isNaN(set))
            return true;
        const now = new Date();
        const t = now.getHours() * 60 + now.getMinutes();
        return t >= rise && t < set;
    }

    function fetch() {
        if (Cfg.weatherCity)
            root.fetchWttr(Cfg.weatherCity);
        else
            root.config.connectSource(root.widgetCmd);
    }

    // re-read on every fetch, so a place changed in the widget shows by the
    // next one
    readonly property P5Support.DataSource config: P5Support.DataSource {
        engine: "executable"
        connectedSources: []

        onNewData: (cmd, data) => {
            disconnectSource(cmd);
            if (cmd === root.widgetCmd)
                root.fromWidget(data["stdout"] ?? "");
        }
    }

    // the first widget with a place: {provider, name, id}, or null. Plasma
    // 6.8 keeps provider and placeInfo ("Jakarta, Indonesia, ID|1642911");
    // older ones kept it all in source ("bbcukmet|weather|Jakarta…|1642911")
    function widgetPlace(text) {
        for (const group of String(text).split("--\n")) {
            const keys = {};
            for (const line of group.split("\n")) {
                const i = line.indexOf("=");
                if (i > 0)
                    keys[line.slice(0, i)] = line.slice(i + 1);
            }
            let provider = keys.provider ?? "";
            let info = keys.placeInfo ?? "";
            if (!info && keys.source) {
                const parts = keys.source.split("|");
                provider = parts[0];
                info = parts.slice(2).join("|");
            }
            if (!provider || !info)
                continue;
            const parts = info.split("|");
            return {
                provider: provider,
                name: keys.placeDisplayName || parts[0],
                id: parts.length > 1 ? parts[parts.length - 1] : ""
            };
        }
        return null;
    }

    function fromWidget(text) {
        const w = root.widgetPlace(text);
        if (w && w.provider === "bbcukmet" && /^\d+$/.test(w.id))
            root.fetchBbc(w.id, w.name);
        else
            root.fetchWttr(w ? w.name : "");
    }

    // BBC drops each hour once it has begun, so the first report left is
    // the coming hour's, at most an hour ahead. BBC failing falls back to
    // wttr.in for the same place
    function fetchBbc(id, name) {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            try {
                if (xhr.status !== 200)
                    throw new Error(`BBC ${xhr.status}`);
                const d = JSON.parse(xhr.responseText);
                const days = d.forecasts ?? [];
                let hour = null;
                for (const day of days) {
                    const reports = day?.detailed?.reports ?? [];
                    if (reports.length > 0) {
                        hour = reports[0];
                        break;
                    }
                }
                if (!hour || typeof hour.temperatureC !== "number")
                    throw new Error("BBC: no hourly report");
                root.temp = hour.temperatureC + "°";
                root.desc = hour.weatherTypeText ?? "";
                // a type outside 0–30 has no code: iconFor guesses from desc
                root.code = root.bbcCodes[hour.weatherType] ?? String(hour.weatherType);
                root.city = d.location?.name ?? name;
                const sum = days[0]?.summary?.report;
                root.day = sum ? root.isDay(sum.sunrise, sum.sunset) : true;
                root.ready = true;
            } catch (e) {
                root.fetchWttr(name);
            }
        };
        xhr.open("GET", `https://weather-broker-cdn.api.bbci.co.uk/en/forecast/aggregated/${id}`);
        xhr.send();
    }

    // place: a city or place name; empty = wttr.in finds it from the IP
    function fetchWttr(place) {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE || xhr.status !== 200)
                return;
            try {
                const d = JSON.parse(xhr.responseText);
                const cur = d.current_condition[0];
                root.temp = cur.temp_C + "°";
                root.desc = cur.weatherDesc[0].value;
                root.code = cur.weatherCode;
                const area = d.nearest_area && d.nearest_area[0];
                root.city = area ? area.areaName[0].value : "";
                const astro = d.weather && d.weather[0] && d.weather[0].astronomy && d.weather[0].astronomy[0];
                root.day = astro ? root.isDay(astro.sunrise, astro.sunset) : true;
                root.ready = true;
            } catch (e) {}
        };
        const lugar = place ? encodeURIComponent(place) : "";
        xhr.open("GET", `https://wttr.in/${lugar}?format=j1`);
        xhr.send();
    }

    // ciudad cambiada a mano: refresca ya, no esperar los 15 min del tick
    readonly property Connections watchCity: Connections {
        target: Cfg
        function onWeatherCityChanged() {
            root.fetch();
        }
    }

    readonly property Timer tick: Timer {
        interval: 900000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.fetch()
    }
}
