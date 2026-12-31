<div align="center">

# Free Games Lantern

Jogos grátis direto no seu painel.

**Português** | [English](README-en-US.md)

<img src="https://raw.githubusercontent.com/lubisca/retro-badges/main/assets/LINUX-button.png" height="28" alt="Linux">
<img src="https://raw.githubusercontent.com/lubisca/retro-badges/main/assets/JS-button.png" height="28" alt="JavaScript">

</div>

Widget para o painel do KDE Plasma 6 que mostra os jogos grátis da Steam, Epic Games, GOG e outras lojas.

O preço original aparece em reais. Quando ele é convertido do dólar, vem com ≈ e serve só de referência. Quando o jogo também está na Steam, aparece a porcentagem de avaliações positivas dos jogadores. Dá para marcar jogos como vistos, escolher as lojas e receber aviso quando aparecer um novo.

## Instalação

```bash
git clone https://github.com/lubisca/free-games-lantern
kpackagetool6 -t Plasma/Applet -i free-games-lantern
```

## Feito com IA

Todo o código e este texto foram escritos pelo Claude, uma IA da Anthropic. A ideia, a direção e as opiniões sobre o resultado são de [Lubisca08](https://lubisca.carrd.co/).

A IA testou apenas partes da lógica, com dados de exemplo, e não houve auditoria de segurança. O widget consulta o GamerPower, a AwesomeAPI, a Steam e a Epic, e abre no navegador os links enviados pelo GamerPower.

## Créditos

Ofertas do [GamerPower.com](https://www.gamerpower.com), cotação da [AwesomeAPI](https://docs.awesomeapi.com.br/api-de-moedas) e preços das lojas Steam e Epic Games. Projeto não oficial, sem vínculo com essas empresas, o KDE ou a Anthropic.

Licença [GPL-3.0-or-later](LICENSE).

<div align="center">

<a href="https://github.com/lubisca"><img src="https://raw.githubusercontent.com/lubisca/retro-badges/main/assets/GITHUB-button.png" height="28" alt="GitHub"></a>
<a href="https://x.com/lubisca08"><img src="https://raw.githubusercontent.com/lubisca/retro-badges/main/assets/TWITTER-button.png" height="28" alt="Twitter"></a>
<a href="https://www.instagram.com/ryzu.studio/"><img src="https://raw.githubusercontent.com/lubisca/retro-badges/main/assets/INSTAGRAM-button.png" height="28" alt="Instagram"></a>
<a href="https://lubisca.carrd.co/"><img src="https://raw.githubusercontent.com/lubisca/retro-badges/main/assets/PORTFOLIO-button.png" height="28" alt="Site"></a>

</div>
