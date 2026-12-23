"""Redesenha o «1» da Space Grotesk: o risco de cima do original desce até meio do número e lê-se mal.

Muda só os glifos `one` e `one.tf` (contorno e variação do peso); a largura fica igual. A licença
(OFL, sem nomes reservados) permite-o. Correr uma vez sobre o ficheiro original:
    pip install fonttools
    python ferramentas/letra_um.py assets/fonts/SpaceGrotesk-Variable.ttf
"""
import sys

from fontTools.ttLib import TTFont
from fontTools.ttLib.tables._g_l_y_f import GlyphCoordinates

# (peso 300, peso 700) dos 8 pontos do «1»: haste e bandeira
UM = ([(256, 0), (256, 622), (250, 622), (76, 540), (76, 606), (262, 700), (318, 700), (318, 0)],
      [(258, 0), (258, 560), (252, 560), (62, 474), (62, 598), (276, 700), (386, 700), (386, 0)])
TABELA = ([(322, 0), (322, 622), (316, 622), (142, 540), (142, 606), (328, 700), (384, 700), (384, 0)],
          [(288, 0), (288, 560), (282, 560), (100, 474), (100, 598), (306, 700), (418, 700), (418, 0)])


def redesenhar(caminho):
    letra = TTFont(caminho)
    glifos, variacoes = letra['glyf'], letra['gvar'].variations
    for nome, (leve, forte) in {'one': UM, 'one.tf': TABELA}.items():
        g = glifos[nome]
        resto = list(g.coordinates)[8:]
        g.coordinates = GlyphCoordinates(leve + resto)
        g.recalcBounds(glifos)
        largura, _ = letra['hmtx'][nome]
        letra['hmtx'][nome] = (largura, g.xMin)
        (v,) = variacoes[nome]
        v.coordinates[:8] = [(b[0] - a[0], b[1] - a[1]) for a, b in zip(leve, forte)]
    letra.save(caminho)


if __name__ == '__main__':
    redesenhar(sys.argv[1])
