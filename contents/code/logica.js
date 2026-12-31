
function loja(plataformas) {
    var p = (plataformas || "").toLowerCase();
    if (p.indexOf("steam") >= 0) return "steam";
    if (p.indexOf("epic") >= 0) return "epic";
    if (p.indexOf("gog") >= 0) return "gog";
    return "outras";
}

// O GamerPower marca no título, nas plataformas ou na descrição
function celular(j) {
    var p = j.platforms || "";
    return /\((mobile|android|ios)\b/i.test(j.title || "")
        || (/android|\bios\b/i.test(p) && !/\bpc\b/i.test(p))
        || /mobile version|\bandroid\b|\biphone\b/i.test(j.description || "");
}

// Jogos das lojas marcadas
function filtrar(lista, ativas) {
    return lista.filter(function (j) {
        return /pc|steam|epic|gog|itch|drm-free/i.test(j.platforms || "")
            && ativas[loja(j.platforms)]
            && (ativas.celular !== false || !celular(j));
    });
}

// A API manda "AAAA-MM-DD HH:MM:SS" ou "N/A"
function prazo(fim, agora) {
    var m = /^(\d{4})-(\d\d)-(\d\d)[ T](\d\d):(\d\d)/.exec(fim || "");
    if (!m) return i18n("No end date");
    var data = new Date(+m[1], m[2] - 1, +m[3], +m[4], +m[5]);
    var dias = Math.floor((data - agora) / 86400000);
    var dm = m[3] + "/" + m[2];
    if (dias < 0) return i18n("Ending soon (%1)", dm);
    if (dias === 0) return i18n("Ends in less than 24 h (%1)", dm);
    return dias === 1 ? i18n("Until %1 (1 day)", dm) : i18n("Until %1 (%2 days)", dm, dias);
}

var NOMES = { steam: "Steam", epic: "Epic Games", gog: "GOG", outras: "" };
var CORES = { steam: "#1b4f72", epic: "#2f2f2f", gog: "#6c2a8c", outras: "#4d6b53" };

// "Nome (Epic Games) Giveaway" -> "Nome"
function titulo(t) {
    return (t || "").replace(/\([^)]*\)/g, " ")
        .replace(/\b(giveaway|steam key|key)\b/gi, " ")
        .replace(/\s+/g, " ").trim();
}

function chave(t) {
    return titulo(t).toLowerCase().replace(/[^a-z0-9\u00c0-\u024f]/g, "");
}

function reais(valor) {
    var p = valor.toFixed(2).split(".");
    return "R$ " + p[0].replace(/\B(?=(\d{3})+$)/g, ".") + "," + p[1];
}

// store.steampowered.com/api/storesearch: preços em centavos
function precoSteam(dados, nome) {
    var itens = (dados && dados.items) || [];
    for (var i = 0; i < itens.length; i++) {
        var p = itens[i].price;
        if (chave(itens[i].name) === chave(nome) && p && p.currency === "BRL" && p.initial > 0)
            return p.initial / 100;
    }
    return null;
}

// freeGamesPromotions: devolve { chaveDoNome: preço }
function precosEpic(dados) {
    var saida = {};
    var itens = (((dados || {}).data || {}).Catalog || {}).searchStore;
    ((itens && itens.elements) || []).forEach(function (e) {
        var p = e.price && e.price.totalPrice;
        if (p && p.currencyCode === "BRL" && p.originalPrice > 0)
            saida[chave(e.title)] = p.originalPrice / 100;
    });
    return saida;
}

// Preço da loja brasileira; sem ele, converte o dólar e marca com "≈"
function preco(jogo, oficiais, dolar) {
    var oficial = oficiais[jogo.id];
    if (oficial) return reais(oficial);
    var usd = parseFloat((jogo.worth || "").replace(/[$,]/g, ""));
    if (!(usd > 0)) return "";
    return dolar > 0 ? "≈ " + reais(usd * dolar) : "US$ " + usd.toFixed(2);
}

function nomeLoja(j) {
    var l = loja(j.platforms);
    if (l !== "outras") return NOMES[l];
    var p = (j.platforms || "").toLowerCase();
    if (p.indexOf("itch") >= 0) return "itch.io";
    if (p.indexOf("ubisoft") >= 0) return "Ubisoft";
    if (p.indexOf("drm-free") >= 0) return "DRM-Free";
    return i18n("Other stores");
}

function organizar(lista, marcados, mostrarVistos) {
    var ordem = ["steam", "epic", "gog", "outras"];
    return lista.map(function (j) {
        return Object.assign({}, j, {
            loja: loja(j.platforms),
            nomeLoja: nomeLoja(j),
            visto: marcados.indexOf(String(j.id)) >= 0
        });
    }).filter(function (j) {
        return mostrarVistos || !j.visto;
    }).sort(function (a, b) {
        return ordem.indexOf(a.loja) - ordem.indexOf(b.loja);
    });
}

// Agrupa por loja e, dentro dela, o que termina antes vem primeiro.
// O primeiro de cada grupo leva o cabeçalho.
function organizar(lista, marcados, mostrarVistos) {
    var ordem = ["Steam", "Epic Games", "GOG", "itch.io", "Ubisoft", "DRM-Free", i18n("Other stores")];
    function fim(j) { return /^\d/.test(j.end_date || "") ? j.end_date : "9999"; }
    var itens = lista.map(function (j) {
        return Object.assign({}, j, {
            loja: loja(j.platforms),
            nomeLoja: nomeLoja(j),
            visto: marcados.indexOf(String(j.id)) >= 0
        });
    }).filter(function (j) {
        return mostrarVistos || !j.visto;
    }).sort(function (a, b) {
        return ordem.indexOf(a.nomeLoja) - ordem.indexOf(b.nomeLoja) || fim(a).localeCompare(fim(b));
    });
    itens.forEach(function (j, i) {
        j.primeiro = i === 0 || itens[i - 1].nomeLoja !== j.nomeLoja;
        j.total = itens.filter(function (o) { return o.nomeLoja === j.nomeLoja; }).length;
    });
    return itens;
}

// Número do jogo na Steam, só com nome idêntico (evita pegar nota de outro jogo)
function idSteam(dados, nome) {
    var itens = (dados && dados.items) || [];
    for (var i = 0; i < itens.length; i++)
        if (chave(itens[i].name) === chave(nome)) return itens[i].id;
    return null;
}

// IUserReviewsService/GetAppReviews; com menos de 10 avaliações não mostra nota
function nota(dados) {
    var r = (dados && (dados.response || dados)) || {};
    var q = r.query_summary;
    if (!q) return null;
    var positivas = Number(q.total_positive) || 0;
    var total = positivas + (Number(q.total_negative) || 0);
    if (total < 10) return null;
    return { porcento: Math.round(100 * positivas / total), total: total };
}

function milhar(n) {
    return String(n).replace(/\B(?=(\d{3})+$)/g, ".");
}
