import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.components as PC3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami
import org.kde.notification
import "../code/logica.js" as Logica

PlasmoidItem {
    id: root

    property var todos: []
    property var jogos: Logica.filtrar(todos, {
        steam: Plasmoid.configuration.steam,
        epic: Plasmoid.configuration.epic,
        gog: Plasmoid.configuration.gog,
        outras: Plasmoid.configuration.outras,
        celular: Plasmoid.configuration.celular
    })
    property var marcados: Array.from(Plasmoid.configuration.marcados)
    property bool mostrarVistos: false
    property var visiveis: Logica.organizar(jogos, marcados, mostrarVistos)
    readonly property int novosNaoVistos: Logica.organizar(jogos, marcados, false).length
    property var oficiais: ({})   // id -> preço em reais da própria loja
    property real dolar: 0
    property var notas: ({})      // id -> { porcento, total }, avaliações da Steam
    property bool carregando: false
    property string erro: ""

    toolTipMainText: "Free Games Lantern"
    toolTipSubText: erro !== "" ? erro : i18n("%1 to check", novosNaoVistos)

    function buscarJson(url, aoReceber) {
        var xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE || xhr.status !== 200) return;
            try { aoReceber(JSON.parse(xhr.responseText)); }
            catch (e) { console.warn("Free Games Lantern:", url, e); }
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function guardarPreco(id, valor) {
        var copia = Object.assign({}, oficiais);
        copia[id] = valor;
        oficiais = copia;
    }

    // Se alguma consulta falhar, fica o valor convertido
    function buscarPrecos() {
        buscarJson("https://economia.awesomeapi.com.br/json/last/USD-BRL",
                   d => dolar = parseFloat(d.USDBRL.bid) || 0);
        buscarJson("https://store-site-backend-static.ak.epicgames.com/freeGamesPromotions?locale=pt-BR&country=BR&allowCountries=BR", d => {
            var tabela = Logica.precosEpic(d);
            todos.filter(j => Logica.loja(j.platforms) === "epic").forEach(j => {
                var v = tabela[Logica.chave(j.title)];
                if (v) guardarPreco(j.id, v);
            });
        });
        // Jogos de outras lojas também são procurados na Steam, por causa da nota
        todos.filter(j => !notas[j.id]).forEach(j => {
            buscarJson("https://store.steampowered.com/api/storesearch/?cc=BR&l=brazilian&term="
                       + encodeURIComponent(Logica.titulo(j.title)), d => {
                if (Logica.loja(j.platforms) === "steam") {
                    var v = Logica.precoSteam(d, j.title);
                    if (v) guardarPreco(j.id, v);
                }
                var appid = Logica.idSteam(d, j.title);
                if (appid) buscarNota(j.id, appid);
            });
        });
    }

    function buscarNota(id, appid) {
        var pedido = { appid: appid, languages: ["all"], purchase_type: 1, num_per_page: 1 };
        buscarJson("https://api.steampowered.com/IUserReviewsService/GetAppReviews/v1/?input_json="
                   + encodeURIComponent(JSON.stringify(pedido)), d => {
            var n = Logica.nota(d);
            if (!n) return;
            var copia = Object.assign({}, notas);
            copia[id] = n;
            notas = copia;
        });
    }

    function alternarVisto(id) {
        var lista = Array.from(marcados);
        var i = lista.indexOf(String(id));
        if (i >= 0) lista.splice(i, 1); else lista.push(String(id));
        Plasmoid.configuration.marcados = lista.slice(-500);
        marcados = lista.slice(-500);
    }

    function atualizar() {
        if (carregando) return;
        carregando = true;
        var xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            carregando = false;
            limite.stop();
            if (xhr.status === 200 || xhr.status === 201) {
                try {
                    var dados = JSON.parse(xhr.responseText);
                    // 201 = nenhum giveaway no momento (vem um objeto, não uma lista)
                    todos = Array.isArray(dados) ? dados : [];
                    erro = "";
                    buscarPrecos();
                    avisarNovos();
                } catch (e) {
                    erro = i18n("Invalid server response");
                }
            } else {
                erro = i18n("Could not reach GamerPower (%1)", xhr.status);
            }
        };
        limite.pedido = xhr;
        limite.restart();
        xhr.open("GET", "https://www.gamerpower.com/api/giveaways?type=game");
        xhr.send();
    }

    function avisarNovos() {
        var vistos = Array.from(Plasmoid.configuration.vistos);
        var novos = jogos.filter(j => vistos.indexOf(String(j.id)) < 0);
        // Na primeira execução não notifica, para não avisar a lista inteira
        if (novos.length > 0 && Plasmoid.configuration.iniciado && Plasmoid.configuration.notificar) {
            aviso.text = novos.map(j => j.title).slice(0, 5).join("\n");
            aviso.sendEvent();
        }
        Plasmoid.configuration.vistos = vistos.concat(novos.map(j => String(j.id))).slice(-500);
        Plasmoid.configuration.iniciado = true;
    }

    Notification {
        id: aviso
        componentName: "plasma_workspace"
        eventId: "notification"
        title: i18n("New free game!")
        iconName: "applications-games"
    }

    Timer {
        id: limite
        property var pedido: null
        interval: 20000
        onTriggered: if (pedido) pedido.abort()
    }

    Timer {
        interval: Plasmoid.configuration.horas * 3600000
        running: true
        repeat: true
        onTriggered: root.atualizar()
    }

    // Espera um pouco no login até a rede subir
    Timer {
        interval: 5000
        running: true
        onTriggered: root.atualizar()
    }

    Plasmoid.contextualActions: [
        PlasmaCore.Action {
            text: i18n("Refresh now")
            icon.name: "view-refresh"
            onTriggered: root.atualizar()
        }
    ]

    compactRepresentation: MouseArea {
        onClicked: root.expanded = !root.expanded

        Item {
            anchors.centerIn: parent
            width: Math.round(Math.min(parent.width, parent.height) * Plasmoid.configuration.tamanhoIcone / 100)
            height: width

            Kirigami.Icon {
                anchors.fill: parent
                source: "applications-games"
            }
            // 0 = número, 1 = ponto, 2 = nada
            Rectangle {
                readonly property bool ponto: Plasmoid.configuration.indicador === 1
                visible: root.novosNaoVistos > 0 && Plasmoid.configuration.indicador !== 2
                anchors { right: parent.right; bottom: parent.bottom }
                height: Math.round(parent.height * (ponto ? 0.3 : 0.5))
                width: ponto ? height : Math.max(height, numero.implicitWidth + 4)
                radius: height / 2
                color: Kirigami.Theme.highlightColor
                PC3.Label {
                    id: numero
                    visible: !parent.ponto
                    anchors.centerIn: parent
                    text: root.novosNaoVistos
                    color: Kirigami.Theme.highlightedTextColor
                    font.pixelSize: parent.height * 0.8
                    font.bold: true
                }
            }
        }
    }

    fullRepresentation: PlasmaExtras.Representation {
        Layout.minimumWidth: Kirigami.Units.gridUnit * 22
        Layout.minimumHeight: Kirigami.Units.gridUnit * 24
        collapseMarginsHint: true

        header: PlasmaExtras.PlasmoidHeading {
            RowLayout {
                anchors.fill: parent
                PlasmaExtras.Heading {
                    Layout.fillWidth: true
                    level: 3
                    text: i18n("Free games")
                }
                PC3.BusyIndicator {
                    visible: root.carregando
                    Layout.preferredHeight: Kirigami.Units.iconSizes.smallMedium
                    Layout.preferredWidth: Layout.preferredHeight
                }
                PC3.ToolButton {
                    text: i18n("Show seen")
                    icon.name: "view-visible"
                    checkable: true
                    checked: root.mostrarVistos
                    onToggled: root.mostrarVistos = checked
                }
                PC3.ToolButton {
                    icon.name: "view-refresh"
                    enabled: !root.carregando
                    onClicked: root.atualizar()
                }
            }
        }

        footer: PlasmaExtras.PlasmoidHeading {
            position: PC3.ToolBar.Footer
            contentItem: PC3.Label {
                horizontalAlignment: Text.AlignHCenter
                text: (root.erro !== "" ? root.erro + " · " : "")
                      + i18n("Data:") + " <a href='https://www.gamerpower.com'>GamerPower.com</a>"
                wrapMode: Text.WordWrap
                onLinkActivated: link => Qt.openUrlExternally(link)
                font: Kirigami.Theme.smallFont
            }
        }

        PC3.ScrollView {
            anchors.fill: parent

            ListView {
                id: visao
                model: root.visiveis
                clip: true
                spacing: Kirigami.Units.smallSpacing

                PC3.Label {
                    anchors.centerIn: parent
                    visible: visao.count === 0 && !root.carregando
                    text: root.jogos.length > 0 ? i18n("You have seen them all") : i18n("No free games to show")
                }

                delegate: Column {
                    id: linha
                    required property var modelData
                    width: visao.width

                    // Cabeçalho da loja, só no primeiro jogo do grupo
                    Item {
                        visible: linha.modelData.primeiro
                        width: parent.width
                        height: visible ? cabecalho.implicitHeight + Kirigami.Units.largeSpacing * 2 : 0

                        RowLayout {
                            id: cabecalho
                            anchors {
                                left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter
                                leftMargin: Kirigami.Units.largeSpacing; rightMargin: Kirigami.Units.largeSpacing
                            }
                            spacing: Kirigami.Units.largeSpacing
                            Rectangle {
                                Layout.preferredWidth: Kirigami.Units.smallSpacing
                                Layout.preferredHeight: nome.implicitHeight
                                color: linha.modelData.loja === "epic" ? Kirigami.Theme.textColor
                                     : linha.modelData.loja === "steam" ? "#3daee9"
                                     : linha.modelData.loja === "gog" ? "#b36ad6" : "#6fbf73"
                            }
                            PC3.Label {
                                id: nome
                                text: linha.modelData.nomeLoja
                                font.bold: true
                            }
                            PC3.Label {
                                text: linha.modelData.total
                                opacity: 0.6
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: Kirigami.Theme.textColor
                                opacity: 0.2
                            }
                        }
                    }

                    PC3.ItemDelegate {
                        id: item
                        readonly property string valor: Logica.preco(linha.modelData, root.oficiais, root.dolar)
                        width: parent.width
                        onClicked: Qt.openUrlExternally(linha.modelData.open_giveaway_url)

                        contentItem: RowLayout {
                            spacing: Kirigami.Units.largeSpacing
                            opacity: linha.modelData.visto ? 0.5 : 1
                            Image {
                                source: linha.modelData.thumbnail
                                Layout.preferredWidth: Kirigami.Units.gridUnit * 6
                                Layout.preferredHeight: Kirigami.Units.gridUnit * 3.5
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                clip: true
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Kirigami.Units.smallSpacing
                                RowLayout {
                                    Layout.fillWidth: true
                                    PC3.Label {
                                        Layout.fillWidth: true
                                        text: Logica.titulo(linha.modelData.title)
                                        textFormat: Text.PlainText
                                        elide: Text.ElideRight
                                        font.bold: true
                                    }
                                    Rectangle {
                                        visible: Logica.celular(linha.modelData)
                                        Layout.preferredWidth: etiqueta.implicitWidth + Kirigami.Units.largeSpacing
                                        Layout.preferredHeight: etiqueta.implicitHeight + 2
                                        radius: Kirigami.Units.smallSpacing
                                        color: "transparent"
                                        border.color: Kirigami.Theme.neutralTextColor
                                        PC3.Label {
                                            id: etiqueta
                                            anchors.centerIn: parent
                                            text: i18n("Mobile")
                                            color: Kirigami.Theme.neutralTextColor
                                            font: Kirigami.Theme.smallFont
                                        }
                                    }
                                }
                                RowLayout {
                                    PC3.Label {
                                        visible: item.valor !== ""
                                        text: item.valor
                                        font.strikeout: true
                                        opacity: 0.7
                                    }
                                    PC3.Label {
                                        text: i18n("Free")
                                        color: Kirigami.Theme.positiveTextColor
                                        font.bold: true
                                    }
                                }
                                PC3.Label {
                                    readonly property var avaliacao: root.notas[linha.modelData.id]
                                    visible: avaliacao !== undefined
                                    Layout.fillWidth: true
                                    text: avaliacao ? i18n("Steam: %1% positive (%2 reviews)", avaliacao.porcento, Logica.milhar(avaliacao.total)) : ""
                                    elide: Text.ElideRight
                                    font: Kirigami.Theme.smallFont
                                    color: !avaliacao ? Kirigami.Theme.textColor
                                         : avaliacao.porcento >= 70 ? Kirigami.Theme.positiveTextColor
                                         : avaliacao.porcento >= 40 ? Kirigami.Theme.neutralTextColor
                                         : Kirigami.Theme.negativeTextColor
                                }
                                PC3.Label {
                                    Layout.fillWidth: true
                                    text: Logica.prazo(linha.modelData.end_date, new Date())
                                    elide: Text.ElideRight
                                    font: Kirigami.Theme.smallFont
                                    opacity: 0.7
                                }
                            }
                            PC3.ToolButton {
                                icon.name: linha.modelData.visto ? "edit-undo" : "dialog-ok-apply"
                                onClicked: root.alternarVisto(linha.modelData.id)
                                PC3.ToolTip.text: linha.modelData.visto ? i18n("Unmark") : i18n("Mark as seen")
                                PC3.ToolTip.visible: hovered
                            }
                        }
                    }
                }
            }
        }
    }
}
