// What a Chilean wall calendar prints: the saint of each day, the holidays in
// red and the phases of the moon. Months are 0-11, as in Date.
//
// The names come from github.com/teran91/SantoralChile, checked against a
// printed 2026 calendar; one per day, the way those print them.

const MONTHS = ["Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio", "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"];
const DAYS = ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"];

const SAINTS = [
    "María, Madre de Dios|Sn. Basilio|Sta. Genoveva|Sn. Rigoberto|Sta. Emilia|Sta. Wilma|Sn. Raimundo|Sn. Luciano|Sta. Lucrecia|Sn. Gonzalo|Sn. Alejandro|Sn. Julián|Sn. Hilario|Sn. Félix|Sta. Raquel|Sn. Marcelo|Sn. Antonio|Sta. Priscila|Sn. Mario|Sn. Sebastián|Sta. Inés|Sta. Laura Vicuña|Sta. Virginia|Sn. Francisco de Sales|Sta. Elvira|Sn. Timoteo|Sta. Ángela Merici|Sto. Tomás de Aquino|Sn. Valerio|Sta. Martina|Sn. Juan Bosco",
    "Sn. Severiano|Presentación del Señor|Sn. Blas|Sn. Gilberto|Sta. Águeda|Sta. Doris|Sn. Gastón|Sn. Jerónimo Emiliano|Sta. Rebeca|Sta. Escolástica|Ntra. Sra. de Lourdes|Sta. Pamela|Sta. Beatriz|Sn. Valentino|Sn. Faustino|Sn. Samuel|Sn. Alexis|Sta. Bernardita|Sn. Álvaro|Sn. Eleuterio|Sn. Pedro Damián|Sta. Eleonora|Sn. Florencio|Sn. Rubén|Sn. Néstor|Sn. Augusto|Sn. Leandro|Sn. Román|Sn. Osvaldo",
    "Sn. Rosendo|Sn. Lucio|Sn. Celedonio|Sn. Ariel|Sta. Olivia|Sta. Elcira|Sta. Perpetua|Sn. Juan de Dios|Sta. Francisca Romana|Sn. Macario|Sn. Eulogio|Sta. Norma|Sn. Rodrigo|Sta. Matilde|Sta. Luisa de Marillac|Sn. Heriberto|Sn. Patricio|Sn. Cirilo|Sn. José|Sta. Alejandra|Sta. Eugenia|Sta. Lea|Sn. Dimas|Sta. Elba|Anunciación|Sn. Braulio|Sn. Ruperto|Sn. Octavio|Sta. Gladys|Sn. Artemio|Sn. Benjamín",
    "Sn. Hugo|Sta. Sandra|Sn. Ricardo|Sn. Isidoro|Sn. Vicente Ferrer|Sta. Edith|Sn. Juan B. de La Salle|Sta. Constanza|Sn. Demetrio|Sn. Ezequiel|Sn. Estanislao|Sn. Arnoldo|Sn. Martín|Sn. Máximo|Sn. Crescente|Sn. Flavio|Sn. Leopoldo|Sn. Wladimir|Sta. Ema|Sn. Edgardo|Sn. Anselmo|Sta. Karina|Sn. Jorge|Sn. Fidel|Sn. Marcos|Sn. Marcelino|Sta. Zita|Sta. Valeria|Sta. Catalina de Siena|Sn. Amador",
    "Sn. José Obrero|Sn. Atanasio|Santa Cruz|Sn. Felipe y Santiago|Sta. Judit|Sn. Eleodoro|Sta. Domitila|Sn. Segundo|Sn. Isaías|Sn. Antonino|Sta. Estela|Sn. Pancracio|Ntra. Sra. de Fátima|Sn. Matías|Sn. Isidro|Sn. Honorato|Sn. Pascual Bailón|Sta. Érica|Sta. Yvone|Sn. Bernardino|Sn. Constantino|Sta. Rita|Sn. Desiderio|María Auxiliadora|Sn. Beda|Sta. Mariana|Sn. Emilio|Sn. Germán|Sn. Maximiano|Sn. Fernando|Visitación",
    "Sn. Justino|Sn. Erasmo|Sn. Maximiliano|Sta. Frida|Sn. Bonifacio|Sn. Norberto|Sn. Claudio|Sn. Armando|Sn. Efrén|Sta. Paulina|Sn. Bernabé|Sn. Onofre|Sn. Antonio|Sn. Eliseo|Sta. Micaela|Sn. Aurelio|Sn. Ismael|Sn. Salomón|Sn. Romualdo|Sn. Florentino|Sn. Luis Gonzaga|Sto. Tomás Moro|Sn. Marcial|Sn. Juan Bautista|Sn. Guillermo|Sn. Pelayo|Sn. Cirilo|Sn. Ireneo|Sn. Pedro y Sn. Pablo|Sn. Adolfo",
    "Sta. Ester|Sta. Gloria|Sto. Tomás|Sta. Isabel|Sta. Berta|Sta. María Goretti|Sn. Fermín|Sn. Eugenio|Sta. Verónica|Sn. Elías|Sn. Benito|Sta. Filomena|Sta. Teresa de los Andes|Sn. Camilo de Lelis|Sn. Buenaventura|Ntra. Sra. del Carmen|Sta. Carolina|Sn. Federico|Sn. Arsenio|Sta. Marina|Sn. Daniel|Sta. María Magdalena|Sta. Brígida|Sta. Cristina|Sn. Santiago|Sn. Joaquín y Sta. Ana|Sta. Natalia|Sn. Celso|Sta. Marta|Sn. Abdón|Sn. Ignacio de Loyola",
    "Sn. Alfonso|Sn. Eusebio|Sta. Lydia|Sn. Juan M. Vianney|Sn. Osvaldo|Transfiguración|Sn. Cayetano|Sto. Domingo de Guzmán|Sn. Justo|Sn. Lorenzo|Sta. Clara de Asís|Sta. Laura|Sn. Víctor|Sn. Alfredo|Asunción de la Virgen|Sn. Roque|Sn. Jacinto|Sn. Alberto Hurtado|Sn. Mariano|Sn. Bernardo|Sn. Pío X|María Reina|Sn. Donato|Sn. Bartolomé|Sn. Luis Rey|Sn. César|Sta. Mónica|Sn. Agustín|Sta. Sabina|Sta. Rosa de Lima|Sn. Ramón",
    "Sn. Arturo|Sn. Moisés|Sn. Gregorio Magno|Sta. Irma|Sn. Victorino|Sta. Eva|Sta. Regina|Natividad de la Virgen|Sn. Sergio|Sn. Adalberto|Sn. Orlando|Sta. María|Sn. Juan Crisóstomo|Sta. Imelda|Ntra. Sra. de Dolores|Sn. Cornelio|Sn. Roberto|Sn. José de Cupertino|Sn. Jenaro|Sta. Amelia|Sn. Mateo|Sn. Mauricio|Sn. Lino y Sta. Tecla|Ntra. Sra. de la Merced|Sn. Aurelio|Sn. Cosme y Sn. Damián|Sn. Vicente de Paul|Sn. Wenceslao|Sn. Miguel y Sn. Gabriel|Sn. Jerónimo",
    "Sta. Teresa del Niño Jesús|Ángeles Custodios|Sn. Gerardo|Sn. Francisco de Asís|Sta. Flor|Sn. Bruno|Ntra. Sra. del Rosario|Ntra. Sra. de Begoña|Sn. Dionisio|Sn. Francisco de Borja|Sta. Soledad|Ntra. Sra. del Pilar|Sn. Eduardo|Sn. Calixto|Sta. Teresa de Ávila|Sta. Eduvigis|Sn. Ignacio|Sn. Lucas|Sn. Renato|Sta. Irene|Sta. Úrsula|Sta. Sara|Sn. Remigio|Sn. Antonio M. Claret|Sta. Olga|Sn. Darío|Sn. Gustavo|Sn. Simón y Sn. Judas|Sn. Narciso|Sn. Alonso|Sn. Quintín",
    "Todos los Santos|Fieles Difuntos|Sn. Martín de Porres|Sn. Carlos Borromeo|Sta. Silvia|Sn. Leonardo|Sn. Ernesto|Sn. Godofredo|Sn. Teodoro|Sn. León Magno|Sn. Martín de Tours|Sn. Cristián|Sn. Diego|Sn. Humberto|Sn. Alberto Magno|Sta. Margarita|Sta. Isabel de Hungría|Sta. Elsa|Sn. Andrés Avelino|Sn. Edmundo|Presentación de la Virgen|Sta. Cecilia|Sn. Clemente|Sta. Flora|Sta. Catalina Labouré|Sta. Delfina|Sn. Virgilio|Sta. Blanca|Sn. Saturnino|Sn. Andrés",
    "Sta. Florencia|Sta. Viviana|Sn. Francisco Javier|Sta. Bárbara|Sta. Ada|Sn. Nicolás de Bari|Sn. Ambrosio|Inmaculada Concepción|Sta. Jéssica|Ntra. Sra. de Loreto|Sn. Dámaso|Ntra. Sra. de Guadalupe|Sta. Lucía|Sn. Juan de la Cruz|Sn. Reinaldo|Sta. Alicia|Sn. Lázaro|Sta. Sonia|Sn. Urbano|Sn. Abraham|Sn. Pedro Canisio|Sta. Fabiola|Sta. Victoria|Sta. Adela|Natividad del Señor|Sn. Esteban|Sn. Juan Apóstol|Santos Inocentes|Sn. David|Sn. Rogelio|Sn. Silvestre"
].map(m => m.split("|"));

function saint(month, day) {
    return SAINTS[month][day - 1] ?? "";
}

function easter(y) {
    const a = y % 19, b = Math.floor(y / 100), c = y % 100;
    const h = (19 * a + b - Math.floor(b / 4) - Math.floor((b - Math.floor((b + 8) / 25) + 1) / 3) + 15) % 30;
    const l = (32 + 2 * (b % 4) + 2 * Math.floor(c / 4) - h - c % 4) % 7;
    const n = h + l - 7 * Math.floor((a + 11 * h + 22 * l) / 451) + 114;
    return new Date(y, Math.floor(n / 31) - 1, n % 31 + 1);
}

// { "month-day": name }, by today's laws. Elections and one-off holidays are
// decided year by year, so they aren't here.
function holidays(y) {
    const out = {};
    const put = (m, d, name) => {
        const at = new Date(y, m, d);
        out[at.getMonth() + "-" + at.getDate()] = name;
    };
    const weekday = (m, d) => new Date(y, m, d).getDay();
    // Law 19.668: Tuesday to Thursday goes back to Monday, Friday on to the next.
    const toMonday = (m, d, name) => {
        const w = weekday(m, d);
        put(m, w >= 2 && w <= 4 ? d - w + 1 : w === 5 ? d + 3 : d, name);
    };

    put(0, 1, "Año Nuevo");
    if (weekday(0, 2) === 1)
        put(0, 2, "Feriado");
    const e = easter(y);
    put(e.getMonth(), e.getDate() - 2, "Viernes Santo");
    put(e.getMonth(), e.getDate() - 1, "Sábado Santo");
    put(4, 1, "Día del Trabajo");
    put(4, 21, "Glorias Navales");
    // ponytail: the winter solstice, good from 2021 to about 2050.
    put(5, y % 4 < 2 ? 20 : 21, "Pueblos Indígenas");
    toMonday(5, 29, "Sn. Pedro y Sn. Pablo");
    put(6, 16, "Virgen del Carmen");
    put(7, 15, "Asunción de la Virgen");
    if (weekday(8, 18) === 2 || weekday(8, 18) === 6)
        put(8, 17, "Fiestas Patrias");
    put(8, 18, "Independencia Nacional");
    put(8, 19, "Glorias del Ejército");
    if (weekday(8, 19) === 4)
        put(8, 20, "Fiestas Patrias");
    toMonday(9, 12, "Encuentro de Dos Mundos");
    // Law 20.299: a Tuesday goes back to Friday, a Wednesday on to Friday.
    put(9, weekday(9, 31) === 2 ? 27 : weekday(9, 31) === 3 ? 33 : 31, "Iglesias Evangélicas");
    put(10, 1, "Todos los Santos");
    put(11, 8, "Inmaculada Concepción");
    put(11, 25, "Natividad del Señor");
    return out;
}

// Meeus, Astronomical Algorithms, ch. 49, largest terms: minutes off at most.
// `k` counts new moons from January 2000, by quarters.
function phaseTime(k) {
    const T = k / 1236.85, rad = Math.PI / 180, q = Math.round((k - Math.floor(k)) * 4);
    const E = 1 - 0.002516 * T;
    const M = (2.5534 + 29.1053567 * k) * rad, L = (201.5643 + 385.81693528 * k + 0.0107582 * T * T) * rad;
    const F = (160.7108 + 390.67050284 * k - 0.0016118 * T * T) * rad, O = (124.7746 - 1.56375588 * k) * rad;
    const s = Math.sin;
    let c;
    if (q % 2 === 0) {
        c = (q ? -0.40614 : -0.4072) * s(L) + (q ? 0.17302 : 0.17241) * E * s(M) + 0.0161 * s(2 * L) + 0.0104 * s(2 * F) + 0.0074 * E * s(L - M) - 0.00515 * E * s(L + M) + 0.0021 * s(2 * M);
    } else {
        c = -0.62801 * s(L) + 0.17172 * E * s(M) - 0.01183 * E * s(L + M) + 0.00862 * s(2 * L) + 0.00804 * s(2 * F) + 0.00454 * E * s(L - M) + 0.00204 * s(2 * M);
        const w = 0.00306 - 0.00038 * E * Math.cos(M) + 0.00026 * Math.cos(L);
        c += q === 1 ? w : -w;
    }
    c -= 0.00017 * s(O);
    const jde = 2451550.09766 + 29.530588861 * k + 0.00015437 * T * T + c;
    return new Date((jde - 2440587.5) * 86400000 - 70000);
}

// [{ phase: 0 new, 1 waxing, 2 full, 3 waning, days: [..] }] in the order they
// come, a phase that happens twice in the month listed once: "01/30".
function moons(y, month) {
    const out = [];
    for (let i = Math.floor((y + month / 12 - 2000) * 12.3685) * 4 - 6, n = 0; n < 16; n++, i++) {
        const at = phaseTime(i / 4);
        if (at.getFullYear() !== y || at.getMonth() !== month)
            continue;
        const phase = ((i % 4) + 4) % 4, seen = out.find(o => o.phase === phase);
        if (seen)
            seen.days.push(at.getDate());
        else
            out.push({ phase: phase, days: [at.getDate()] });
    }
    return out;
}

// Monday first, 0 where the month isn't.
function weeks(y, month) {
    const lead = (new Date(y, month, 1).getDay() + 6) % 7, last = new Date(y, month + 1, 0).getDate();
    const out = [];
    for (let i = 0; i < lead + last; i += 7)
        out.push([0, 1, 2, 3, 4, 5, 6].map(d => i + d - lead + 1).map(d => d >= 1 && d <= last ? d : 0));
    return out;
}

if (typeof module !== "undefined")
    module.exports = { SAINTS, saint, easter, holidays, moons, phaseTime, weeks };
