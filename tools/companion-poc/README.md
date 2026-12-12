# Prova de conceito do Companion (só imagens de teste)

Mede, em quadros dos vídeos do Trading Hall enviados pelo dono do projeto, se dá para:

1. descartar quadros repetidos (detecção de mudança);
2. reconhecer qual tela está aberta (OCR + duas pistas por tela);
3. extrair os dados do Localizar e da vitrine da Listagem Global.

Não captura a tela, não toca no Roblox e não envia nada para o banco. As imagens e os nomes de jogadores
**não** estão neste repositório (ele é público).

## Resultado (12/12/2026, Tesseract 5.3.4, 1920×1080)

| Medida | Resultado |
| --- | --- |
| Quadros descartados por não mudarem (amostra a 4 quadros/s) | 38,9% (183 de 470) |
| Telas classificadas corretamente | 95,8% (92 de 96); 0 falsos positivos |
| Telas relevantes reconhecidas | 43 de 47 (os 4 erros são o Índice de RAP pessoal, que não interessa ao mercado) |
| Localizar: preço e lotação corretos | 12 de 12 linhas (2 quadros × 6 vendedores) |
| Localizar: nome do vendedor exato | 11 de 12 |
| Vitrine: preços corretos | 8 de 10 |
| Vitrine: notas ("X% abaixo do RAP", "N vendidos em 24 horas") | 10 de 10 |
| Tempo de OCR por quadro | 0,65 s (CPU de servidor, 2 núcleos) |

As regras foram ajustadas olhando esses mesmos quadros, então os números são otimistas.
A validação de verdade precisa de prints novos, de outras resoluções e de outros jogadores.

## Rodar

Requer Tesseract com `por` e `eng`, OpenCV e pytesseract. Coloque os quadros em `frames/`
(`v1_001.jpg`…) e a sequência densa em `/tmp/v1_fast_*.jpg`, depois `python3 poc.py`.
