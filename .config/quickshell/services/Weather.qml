pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Weather service — fetches from wttr.in's JSON API (?format=j1), no API
// key required. Location/units come from Settings.weather. Refetches
// on a timer, and refresh() is exposed for a manual/on-demand trigger.
//
// Sits alongside the other services/ singletons, same multi-singleton-per-
// folder convention as Colors/Settings: import as
//   import qs.services
// then reference Weather.* directly.
Singleton {
    id: root

    property bool loading: false
    property string errorMessage: ""

    property date lastFetchTime

    readonly property string lastFetchTimeString: lastFetchTime ? Qt.formatDateTime(lastFetchTime, "hh:mm") : ""

    // Full parsed payload kept around for anything not surfaced below —
    // avoids adding a new property here every time a section wants one
    // more field out of wttr.in's fairly large response.
    property var raw: null

    property string locationName: ""

    // ---- Organized outputs -------------------------------------------

    // { tempC, minTempC, maxTempC, feelsLikeC, humidity, windSpeedKmph,
    //   windDir, weatherCode, iconName, description }
    // minTempC/maxTempC come from today's forecast day entry, since
    // current_condition itself has no min/max of its own.
    property var current: ({})

    // Up to `hourlySlots` entries, nearest first: { time ("HH:00"), minTempC, maxTempC,
    // weatherCode, iconName, description }.
    //
    // wttr.in's "hourly" data is actually 3-hour steps, not true hourly, so
    // "time" is whichever slot that granularity lands on, formatted onto a
    // clean HH:00 boundary. There's no real min/max for a single point-in-
    // time reading — minTempC and maxTempC are both set to that slot's temp
    // so hourly and daily entries share the same shape either way.
    property var hourlyForecast: []

    // How many 3-hour slots the strip shows. Seven fills the weather tab's
    // wider card; five left a third of it empty.
    readonly property int hourlySlots: 7

    // Up to `dailyDays` entries: { dayName, minTempC, maxTempC, humidity,
    // weatherCode, iconName }.
    //
    // NOT from wttr.in. Its free API only ever returns 3 days, which is why
    // this used to read "today, Thursday, Friday" and stop. Open-Meteo is
    // also key-free and returns a week, so the daily strip comes from there
    // while everything else still comes from wttr.in. wttr's 3 days are
    // still written here first, so a failed or slow second request degrades
    // to what the tab showed before rather than to nothing.
    property var dailyForecast: []

    readonly property int dailyDays: 5

    // Filled from wttr.in's nearest_area, so the daily strip is for exactly
    // the point the rest of the tab describes — resolving the user's
    // location string twice, against two different gazetteers, is how you
    // end up with a forecast for a different Santiago.
    property real latitude: NaN
    property real longitude: NaN

    // ---- Manual refresh --------------------------------------------------
    // Exposed for an on-demand trigger (e.g. a refresh button), separate
    // from the periodic Timer below.

    // wttr.in puts the translation in `lang_<code>` and leaves weatherDesc
    // in English, so this prefers the former and falls back to the latter —
    // which is also what happens for a language it doesn't carry.
    function describe(entry) {
        if (!entry)
            return "";
        const translated = entry["lang_" + Strings.current];
        if (translated && translated[0] && translated[0].value)
            return translated[0].value.trim();
        return entry.weatherDesc && entry.weatherDesc[0] ? entry.weatherDesc[0].value.trim() : "";
    }

    function refresh() {
        loading = true;
        errorMessage = "";
        fetchProcess.running = false; // cancel any in-flight fetch first
        fetchProcess.running = true;
    }

    // Picked from the place search, as "lat,lon". When it's set it wins over
    // the typed name: wttr.in resolves names with its own gazetteer, and a
    // name it reads differently is exactly how you end up looking at the
    // weather in a town that merely sounds like yours. Coordinates can't be
    // misread. The name stays in Settings.weather.location for display and
    // for whoever opens config.json.
    function setPlace(label, latitude, longitude) {
        Settings.weather.location = label;
        Settings.weather.coords = latitude.toFixed(4) + "," + longitude.toFixed(4);
        refresh();
    }

    // Typing a name by hand and pressing enter drops back to letting
    // wttr.in resolve it.
    function setPlaceByName(name) {
        Settings.weather.location = name;
        Settings.weather.coords = "";
        refresh();
    }

    function buildUrl() {
        const coords = Settings.weather.coords ?? "";
        const location = coords.length > 0 ? coords : encodeURIComponent(Settings.weather.location);
        const units = Settings.weather.units === "imperial" ? "u" : Settings.weather.units === "metric" ? "m" : "";
        const unitsParam = units ? "&" + units : "";
        // wttr.in will translate the conditions itself given a lang, and
        // returns them alongside the English ones as `lang_<code>`. Asking
        // the provider beats keeping a table of its vocabulary in step with
        // whatever it decides to return.
        const lang = Strings.current === "en" ? "" : "&lang=" + Strings.current;
        return "https://wttr.in/" + location + "?format=j1" + unitsParam + lang;
    }

    Process {
        id: fetchProcess
        command: ["curl", "-s", root.buildUrl()]

        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false;
                try {
                    root.applyPayload(JSON.parse(text));
                    root.lastFetchTime = new Date();
                } catch (e) {
                    root.errorMessage = "Failed to parse weather data: " + e;
                }
            }
        }
    }

    // wttr.in's date-only strings ("2026-07-28") get parsed as UTC midnight
    // by `new Date(str)`, which can land on the wrong local day depending on
    // timezone — anywhere west of UTC (e.g. Chile) that's a real off-by-one
    // risk right around midnight. Splitting the string and using the
    // local-time Date constructor avoids that entirely.
    function parseWttrDate(dateStr) {
        const parts = dateStr.split("-").map(Number);
        return new Date(parts[0], parts[1] - 1, parts[2]);
    }

    // wttr.in's hourly "time" field is "0".."2100" (HHMM, no leading zeros,
    // no colon), always landing on a 3-hour boundary — this just formats it
    // onto a clean "HH:00" string.
    function formatWttrTime(timeStr) {
        const padded = timeStr.padStart(4, "0");
        return padded.slice(0, 2) + ":00";
    }

    // Parses a 12-hour "HH:MM AM/PM" string (wttr.in's astronomy block
    // format) onto the given calendar date, returning a Date.
    function parseAmPmTime(dateObj, timeStr) {
        const match = /(\d+):(\d+)\s*(AM|PM)/i.exec(timeStr || "");
        if (!match)
            return null;

        let hour = parseInt(match[1], 10);
        const minute = parseInt(match[2], 10);
        const meridiem = match[3].toUpperCase();
        if (meridiem === "PM" && hour !== 12)
            hour += 12;
        if (meridiem === "AM" && hour === 12)
            hour = 0;

        const result = new Date(dateObj);
        result.setHours(hour, minute, 0, 0);
        return result;
    }

    // Whether entryDate falls between that day's actual sunrise/sunset —
    // more accurate than a fixed hour cutoff since sunrise/sunset shifts
    // with season and location. astronomy is a day's astronomy[0] object
    // (or null, in which case this defaults to "day" rather than guessing).
    function isDaytime(entryDate, astronomy) {
        if (!astronomy)
            return true;

        const sunrise = parseAmPmTime(entryDate, astronomy.sunrise);
        const sunset = parseAmPmTime(entryDate, astronomy.sunset);
        if (!sunrise || !sunset)
            return true;

        return entryDate >= sunrise && entryDate < sunset;
    }

    function applyPayload(data) {
        raw = data;

        const area = data.nearest_area && data.nearest_area[0];
        // With coordinates from the place search, the name the user picked
        // wins: wttr.in answers with its own nearest known area, which for
        // the centre of Santiago is the commune of Vitacura — correct, and
        // not what anybody who typed "Santiago" wants to read.
        const picked = (Settings.weather.coords ?? "").length > 0;
        locationName = picked ? Settings.weather.location : (area ? [area.areaName[0].value, area.country[0].value].filter(Boolean).join(", ") : Settings.weather.location);
        latitude = area ? parseFloat(area.latitude) : NaN;
        longitude = area ? parseFloat(area.longitude) : NaN;

        const days = data.weather || [];
        const todayEntry = days[0];
        const todayAstronomy = todayEntry && todayEntry.astronomy ? todayEntry.astronomy[0] : null;

        // ---- Current -----------------------------------------------------

        const cc = data.current_condition && data.current_condition[0];
        if (cc) {
            const code = parseInt(cc.weatherCode, 10);
            const now = new Date();
            current = {
                tempC: parseFloat(cc.temp_C),
                minTempC: todayEntry ? parseFloat(todayEntry.mintempC) : NaN,
                maxTempC: todayEntry ? parseFloat(todayEntry.maxtempC) : NaN,
                feelsLikeC: parseFloat(cc.FeelsLikeC),
                humidity: parseInt(cc.humidity, 10),
                windSpeedKmph: parseFloat(cc.windspeedKmph),
                windDir: cc.winddir16Point || "",
                weatherCode: code,
                iconName: iconForCode(code, isDaytime(now, todayAstronomy)),
                artName: artForCode(code, isDaytime(now, todayAstronomy)),
                description: root.describe(cc)
            };
        }

        // ---- Hourly (next 5 slots, spanning day boundaries if needed) -----

        const now2 = new Date();
        const allHourly = [];

        for (const day of days) {
            const dayDate = parseWttrDate(day.date);
            const astronomy = day.astronomy && day.astronomy[0] ? day.astronomy[0] : null;

            for (const h of (day.hourly || [])) {
                const hhmm = parseInt(h.time, 10); // e.g. 0, 300, 1800
                const hour = Math.floor(hhmm / 100);
                const entryDate = new Date(dayDate);
                entryDate.setHours(hour, 0, 0, 0);

                const code = parseInt(h.weatherCode, 10);

                allHourly.push({
                    dateTime: entryDate,
                    time: formatWttrTime(h.time),
                    tempC: parseFloat(h.tempC),
                    humidity: parseInt(h.humidity, 10),
                    weatherCode: code,
                    iconName: iconForCode(code, isDaytime(entryDate, astronomy)),
                    description: root.describe(h)
                });
            }
        }

        hourlyForecast = allHourly.sort((a, b) => a.dateTime - b.dateTime).filter(entry => entry.dateTime > now2).slice(0, root.hourlySlots).map(entry => ({
                    time: entry.time,
                    tempC: entry.tempC,
                    humidity: entry.humidity,
                    weatherCode: entry.weatherCode,
                    iconName: entry.iconName,
                    description: entry.description
                }));

        // ---- Daily (up to 5 — wttr.in's free API typically returns 3) -----

        dailyForecast = days.slice(0, 5).map(day => {
            // Representative condition for the day: the 12:00 slot (index 4
            // in the 3-hourly array) reads better for an icon/summary than
            // midnight would.
            const hourly = day.hourly || [];
            const midday = hourly[4] || hourly[0] || null;
            const code = midday ? parseInt(midday.weatherCode, 10) : 0;

            const middayDate = parseWttrDate(day.date);
            middayDate.setHours(12, 0, 0, 0);
            const astronomy = day.astronomy && day.astronomy[0] ? day.astronomy[0] : null;

            return {
                dayName: parseWttrDate(day.date).toLocaleDateString(Strings.locale, "dddd"),
                minTempC: parseFloat(day.mintempC),
                maxTempC: parseFloat(day.maxtempC),
                humidity: parseInt(midday.humidity, 10),
                weatherCode: code,
                iconName: iconForCode(code, isDaytime(middayDate, astronomy)),
                description: root.describe(midday)
            };
        });

        // Now go get the rest of the week.
        if (!isNaN(latitude) && !isNaN(longitude)) {
            dailyProcess.running = false;
            dailyProcess.running = true;
        }
    }

    // ---- Daily forecast (Open-Meteo) -----------------------------------

    function buildDailyUrl() {
        const unit = Settings.weather.units === "imperial" ? "&temperature_unit=fahrenheit" : "";
        return "https://api.open-meteo.com/v1/forecast?latitude=" + root.latitude + "&longitude=" + root.longitude + "&daily=weather_code,temperature_2m_max,temperature_2m_min,relative_humidity_2m_mean&timezone=auto&forecast_days=" + root.dailyDays + unit;
    }

    Process {
        id: dailyProcess

        command: ["curl", "-s", root.buildDailyUrl()]

        stdout: StdioCollector {
            onStreamFinished: {
                // Deliberately silent on failure: dailyForecast already
                // holds wttr.in's three days by the time this runs, and
                // replacing a working strip with an error is worse than
                // showing three days instead of five.
                try {
                    root.applyDaily(JSON.parse(text));
                } catch (e) {}
            }
        }
    }

    function applyDaily(data) {
        const d = data && data.daily;
        if (!d || !d.time || d.time.length === 0)
            return;

        const out = [];
        for (let i = 0; i < d.time.length; i++) {
            const code = d.weather_code[i];
            // Every entry stands for its own midday, so the day/night
            // variants always resolve to the day one.
            const category = root.wmoToCategory(code);
            const variant = (category === "clear" || category === "partly-cloudy") ? "day-" + category : category;

            out.push({
                dayName: parseWttrDate(d.time[i]).toLocaleDateString(Strings.locale, "dddd"),
                minTempC: d.temperature_2m_min[i],
                maxTempC: d.temperature_2m_max[i],
                humidity: Math.round(d.relative_humidity_2m_mean[i]),
                weatherCode: code,
                iconName: "weather/aero/" + variant + ".png"
            });
        }
        dailyForecast = out;
    }

    // Open-Meteo speaks WMO codes, wttr.in speaks WorldWeatherOnline's —
    // different numbering for the same sky, so the daily strip needs its
    // own table onto the same icon categories _codeToIcon maps to.
    function wmoToCategory(code) {
        switch (code) {
        case 0:
            return "clear";
        case 1:
        case 2:
            return "partly-cloudy";
        case 3:
            return "overcast";
        case 45:
        case 48:
            return "fog";
        case 51:
        case 53:
        case 55:
            return "drizzle";
        case 56:
        case 57:
        case 66:
        case 67:
            return "sleet";      // freezing drizzle / freezing rain
        case 61:
        case 80:
            return "sprinkle";   // slight rain / slight showers
        case 63:
        case 65:
        case 81:
        case 82:
            return "rain";
        case 71:
        case 73:
        case 75:
        case 77:
        case 85:
        case 86:
            return "snow";
        case 95:
            return "thunderstorm";
        case 96:
        case 99:
            return "hail";       // thunderstorm with hail
        default:
            return "default";
        }
    }

    // ---- weatherCode -> bundled icon name -----------------------------
    // wttr.in's weatherCode mostly comes from WorldWeatherOnline's condition
    // table (~35 distinct codes — e.g. "Patchy light rain", "Moderate rain
    // shower", "Torrential rain shower" are all separately coded), plus a
    // couple of extra codes (149 "Smoky haze", 152 "Smog") that show up in
    // practice but aren't part of that standard table.
    // Expects assets/icons/weather/<name>.svg for each category below.

    readonly property var _codeToIcon: ({
            113: "clear",
            116: "partly-cloudy",
            119: "cloudy",
            122: "overcast",
            143: "fog",
            149: "fog"     // Smoky haze (non-standard, seen in practice)
            ,
            152: "fog"     // Smog (non-standard, seen in practice)
            ,
            176: "sprinkle",
            179: "snow",
            182: "sleet",
            185: "sleet",
            200: "thunderstorm",
            227: "snow",
            230: "snow",
            248: "fog",
            260: "fog",
            263: "sprinkle",
            266: "sprinkle",
            281: "sleet",
            284: "sleet",
            293: "sprinkle",
            296: "sprinkle",
            299: "drizzle",
            302: "drizzle",
            305: "rain",
            308: "rain",
            311: "sleet",
            314: "sleet",
            317: "sleet",
            320: "sleet",
            323: "snow",
            326: "snow",
            329: "snow",
            332: "snow",
            335: "snow",
            338: "snow",
            350: "hail",
            353: "sprinkle",
            356: "rain",
            359: "rain",
            362: "sleet",
            365: "sleet",
            368: "snow",
            371: "snow",
            374: "sleet",
            377: "hail",
            386: "thunderstorm",
            389: "thunderstorm",
            392: "thunderstorm",
            395: "thunderstorm"
        })

    // Only clear/partly-cloudy have day-/night- variants — isDay is ignored
    // for every other category, and also tolerated as undefined by callers
    // that don't care (falls through to the plain category name).
    function variantForCode(code, isDay) {
        const category = _codeToIcon[code] || "default";
        const hasDayNightVariant = category === "clear" || category === "partly-cloudy";
        return hasDayNightVariant && typeof isDay === "boolean" ? (isDay ? "day-" : "night-") + category : category;
    }

    // Two renderings of the same condition, same variant name in both sets:
    //
    //   aero/ — the small glossy symbol, for the bar and the forecast rows.
    //   art/  — the big illustration behind the current conditions.
    //
    // Both are PNG, and both are full-colour, so every Icon showing one has
    // to set `tint: false` or it gets flattened to a single theme colour.
    // The original monochrome SVGs are still in weather/ as a fallback.
    function iconForCode(code, isDay) {
        return "weather/aero/" + root.variantForCode(code, isDay) + ".png";
    }

    function artForCode(code, isDay) {
        return "weather/art/" + root.variantForCode(code, isDay) + ".png";
    }

    // ---- Periodic refresh ------------------------------------------------

    // Changing the language changes the request, so the cached response is
    // the wrong one from that moment.
    Connections {
        target: Strings

        function onCurrentChanged() {
            root.refresh();
        }
    }

    Timer {
        interval: 15 * 60 * 1000 // 15 minutes
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
