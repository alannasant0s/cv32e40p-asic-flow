# E03 — Violações elétricas na síntese

**Pergunta:** por que a síntese pode terminar com violações de transição e capacitância, e em que etapa elas devem ser corrigidas?
**Nível:** avançada. Onde termina a "síntese lógica" no nosso fluxo é uma pergunta ao professor, levando este estudo.
**Situação:** respondido. Professor (R19): a síntese pode terminar com poucas violações, a ferramenta ajusta depois. Medido: 1351 na síntese → 7 no placement (até 0.36 fF). Falta conferir que o resíduo zera no 07/08

## Por que este estudo existe

Violações elétricas em massa não são aceitáveis (requisito do projeto,
`docs/requisitos-professor.md`): ninguém corrige centenas de redes à mão. O
nosso `03_synth.tcl` para o `compile_fusion` antes das etapas físicas, e é
provável que parte das correções elétricas só aconteça depois. Precisamos
saber, com fonte e medida, de onde vêm as violações que sobrarem no fim da
síntese, contar direito (cada rede uma vez) e saber em que etapa elas são
corrigidas, para propor ao professor onde termina a síntese lógica.

## O que precisamos saber

- **Transição** é o tempo que um sinal leva para subir ou descer. A biblioteca
  define um máximo (`max_transition`). Acima dele, o atraso calculado deixa de
  ser confiável e a célula seguinte sofre.
- **Capacitância** é a carga que uma saída alimenta: os pinos de entrada
  ligados nela mais o fio. Cada saída de célula tem um máximo
  (`max_capacitance`).
- **Fanout** é o número de pinos de entrada ligados numa saída. Fanout alto
  passa dos dois limites. A correção é uma árvore de buffers: dividir a carga.
- **Cascata:** uma saída sobrecarregada (capacitância) gera uma transição
  lenta, e essa transição lenta aparece como violação de transição nas
  células seguintes. Uma causa pode virar várias violações.
- **Contagem:** o `report_constraint` lista as violações **por cenário**. A
  mesma rede pode aparecer no ss, no tt e no ff, e nos dois tipos. Somar tudo
  conta a mesma rede várias vezes.
- O nosso `03_synth.tcl` roda o `compile_fusion` só até a etapa `logic_opto`.
  Pelo comentário do script (do `man compile_fusion`), as árvores de buffer
  para fanout alto são da etapa `initial_drc`, que vem **depois** do placement
  grosseiro e roda no `06_place.tcl`. Isso é uma hipótese a provar.

## Fonte primária

- `man compile_fusion`: o que cada etapa faz; o que diz sobre `logic_opto` e
  `initial_drc`.
- `man report_constraint`.

## Experimento (rodado por nós)

1. `man compile_fusion`: anotar com as nossas palavras o que cada uma das 7
   etapas faz e em qual delas as violações elétricas são tratadas.
2. **Contar direito.** Depois do 03:
   `grep -B3 "Number of" rpt/03_violacoes_eletricas.rpt` dá a contagem por
   corner e por tipo. Depois, contar as **redes únicas** (cada rede uma vez,
   em qualquer corner e tipo). Anotar os dois números e dizer qual deles vai
   no relatório.
3. **Controle: onde as violações nascem.** No bloco 3.1 (depois do
   `initial_map`) e no 3.2 (depois do `logic_opto`), rodar o mesmo
   `report_constraint -all_violators -max_transition -max_capacitance -scenarios [all_scenarios]`.
   Se o número cai do 3.1 para o 3.2, o `logic_opto` também corrige parte
   delas. Se não cai, ele não trata disso.
4. **Causa.** Pegar as 3 piores redes de capacitância. Para cada uma, contar
   só os pinos de entrada ligados (o fanout; sem contar quem dirige a rede):
   `sizeof_collection [get_pins -of_objects [get_nets <rede>] -filter "direction==in"]`.
   Depois do flat, use o nome exatamente como aparece no relatório. Se o
   fanout for alto, a explicação "falta árvore de buffers" ganha força.
   Conferir também se há violação de `max_fanout` no relatório.
5. **O que o 06 corrige.** Seguir até o 06 e comparar
   `rpt/06_violacoes_eletricas.rpt`. Atenção: o 06 roda várias etapas
   (`initial_place`, `initial_drc`, `initial_opto`...). Se as violações
   caírem, isso mostra que **o 06** corrige, não que foi só o `initial_drc`.
6. **Levar ao professor uma proposta, não só uma pergunta.** Exemplo:
   "A síntese lógica (até `logic_opto`) termina com N redes únicas violando,
   quase todas de fanout alto (dados). O placement (06) deixa M. Opções:
   (a) aceitar a síntese assim e exigir zero a partir do 06; (b) rodar a
   síntese até uma etapa que corrija, se houver (o que o `man` mostrar no
   passo 1). Qual o senhor considera o fim da síntese lógica?"

## Evidência já observada

Rodada `pnr_hvt_20261117-170523` (03): transição / capacitância por corner:
ff 55 / 1202, ss 560 / 1340, tt 308 / 1288. Contando cada rede uma vez, são
1340 redes, igual ao "Nets with Violations" do `report_qor`. Redes que
aparecem em mais corners e tipos: `core_i/useincr_addr_ex`, `core_i/N30553`,
`core_i/N29574` (falta medir o fanout delas, passo 4).

Leitura de 18/11 (`rpt/03_violacoes_eletricas.rpt`, ss): os limites
estourados são de células de força pequena (727 redes com limite de 8 fF,
396 de 16 fF e 217 de 32 fF). Quem dirige a rede é quase sempre o pino `Y`
de uma porta lógica (827) ou o `Q` de um flip-flop (468). A pior é
`core_i/phfnn_32768`, com 111,61 fF para um limite de 32 fF. Na transição,
as piores são `mult_operand_a_ex[*]` (0,60 ns para 0,21 ns). Nenhuma rede
de clock ou reset na lista.

Rodada `pnr_hvt_20261210-130417` (10/12, Alanna; carga de saída 1 fF),
`report_constraint -all_violators -max_capacitance -scenarios func_ss`:

- Por cenário: capacitância ss 1351 / tt 1302 / ff 1222; transição ss 528 /
  tt 371 / ff 46. As 1351 do ss são o "Nets with DRC Violations" do
  `report_qor`.
- Excesso sobre o limite, no ss: **16 redes até 0,1 fF, 684 entre 0,1 e
  10 fF, 651 acima de 10 fF**. A hipótese de que a maioria seria marginal
  está errada: quase metade passa com folga.
- As 5 piores e o fanout de cada uma (passo 4):

| Rede | Limite (fF) | Real (fF) | Fanout | Quem dirige |
|---|---|---|---|---|
| `core_i/N18016` | 16 | 91.18 | 72 | `A22644/Y` |
| `core_i/ctmn_20418` | 8 | 81.75 | 65 | `ctmi_14925/Y` |
| `core_i/phfnn_26967` | 32 | 98.33 | 74 | `phfnr_buf_21967/Y` (buffer já inserido) |
| `core_i/useincr_addr_ex` | 16 | 82.33 | 33 | `id_stage_i/prepost_useincr_ex_o_reg/Q` |
| `core_i/pc_set` | 16 | 78.69 | 59 | `ctmi_23542/Y` |

- Exemplos do fim da lista: `mult_operand_a_ex[11]` e
  `register_file_i/mem[9][12]`, fanout 3, excesso de centésimos de fF
  (flip-flop X1 com a estimativa de fio).
- **Placement (06), 10/12:** de 1351 para **7** redes (só no ss, excesso
  máximo 0.36 fF, 5 delas em árvores de buffer criadas pela ferramenta,
  `HFSNET`). A hipótese se confirma quase inteira: o 06 corrige sozinho.
  Repetir o `final_opto` numa cópia deixou 3 (até 0.11 fF), duas novas: a
  ferramenta otimiza até o limite da biblioteca, sem margem, e no ss (Cmax)
  sobra resíduo. Hipótese (sugestão de uma colega de outra dupla, não do
  professor): um `set_max_capacitance` um pouco abaixo do limite daria a
  margem. Só testar se o resíduo não zerar no 07/08 (ADR-018).
- Leitura: as piores são sinais de controle (por exemplo `pc_set`,
  `useincr_addr_ex`) que vão para dezenas de entradas a partir de uma
  célula só. Isso confirma a causa "falta árvore de buffers", que é o que o
  `initial_drc` do 06 faz. O teste decisivo é o critério 06.4 (zero no 06).

## Resultado anotado

| Etapa | Quem rodou | Transição ss / tt / ff | Capacitância ss / tt / ff | Redes únicas | Observação |
|---|---|---|---|---|---|
| 3.1 (initial_map) | | | | | |
| 3.2 (logic_opto), `pnr_hvt_20261210-130417` | Alanna | 528 / 371 / 46 | 1351 / 1302 / 1222 | 1351 | 651 redes acima de 10 fF de excesso; piores com fanout 33 a 74 |
| 06 (`pnr_hvt_20261210-130417`) | Alanna | 0 / 0 / 0 | 7 / 0 / 0 | 7 | excesso de 0.00 a 0.36 fF, 5 em `HFSNET`; com `final_opto` repetido: 3 (2 novas), até 0.11 fF |

## Conclusão

(preencher)

## Decisão

Proposta da dupla (18/11), levada ao professor: a síntese lógica termina no
`logic_opto` com as violações relatadas e explicadas (critério 03.3), e o
zero é exigido no 06 (critério 06.4), corrigido pela ferramenta. Não mudar
o `03_synth.tcl` antes da resposta dele.
