# Critérios de aceite por etapa

Autores: Alanna Santos e Apolonio Neto. Projeto da dupla na residência CI Expert,
polo UFCG (trilha de Physical Design), 2026.

Uma etapa só está pronta quando **todos** os critérios dela passam, conferidos
por nós com `report_*`, `check_*` e `grep`. Se um critério não passa, a etapa
não está pronta. Nesse caso o resultado pode ir ao professor como
**pergunta**, com o estudo e uma proposta, nunca como entrega.

**Regra geral de timing** (requisito do projeto, `docs/requisitos-professor.md`):
violação aceitável é **menor que 0,01 ns**. Em número: **WNS > −0,01 ns**
(−0,009 passa; −0,01 não passa), lido com
`report_qor -summary -significant_digits 3` (com 2 casas, −0,009 aparece como
−0,01). Aplicar essa regra nos três corners e também ao hold é leitura nossa
do requisito: confirmar com o professor.

Os critérios de timing valem **nos três corners** (ss 0,95 V 125 °C, tt 1,05 V
25 °C, ff 1,16 V −40 °C; decisão sobre corners em `docs/decisions.md`). Um
número de um corner só não basta.

Onde um critério diz "valor do estudo Exx", o número ainda não foi decidido:
sai do estudo e da resposta do professor. Não inventar um limite antes disso.

## Etapa 02 — corners, cenários e SDC

| # | Critério | Como conferir |
|---|---|---|
| 02.1 | Cada corner pegou a biblioteca certa | `report_pvt`: sem PVT-030, sem "mismatch" nos três |
| 02.2 | Os três cenários analisam setup e hold | `report_scenarios`: Setup e Hold "true" nas três linhas |
| 02.3 | Clock com o período do projeto | `report_clocks`: período 8 |
| 02.4 | Nada sem constraint | `check_timing`: sem entrada sem atraso, sem flip-flop sem clock, sem laço |
| 02.5 | Só as exceções que decidimos | `report_exceptions`, `report_case_analysis`: só o `scan_cg_en_i = 0` |
| 02.6 | Margens em vigor registradas | anotar derate e incerteza em uso (estudo E08) |

## Etapa 03 — síntese lógica

| # | Critério | Como conferir |
|---|---|---|
| 03.1 | Setup nos três corners | `report_qor -summary`: WNS de setup > −0,01 ns nas linhas `func_ss`, `func_tt`, `func_ff`. Anotar também a folga registrador → registrador: a síntese ainda não tem fios reais, então folga zero aqui tende a virar violação no placement |
| 03.2 | Hold relatado nos três corners e explicado | parte de hold do `report_qor -summary` nos três corners: números relatados e pior caminho lido e explicado (estudo E07), sem limite próprio até a resposta do professor. O hold tem que fechar no 07 (critério 07.1) |
| 03.3 | Violações elétricas relatadas e explicadas | contagem por corner e por **rede única**, com a causa (estudo E03). A síntese para no `logic_opto`, antes do placement; a correção automática é do `initial_drc`, no 06. **Zero é exigido a partir do 06 (critério 06.4)**, sem correção à mão (R11). Proposta levada ao professor |
| 03.4 | Caminhos entrada → saída | `rpt/03_timing_in2out.rpt` (um bloco por cenário): nenhum violando, ou explicado no estudo E04. Avisos TIM-010 em bits que o RTL não usa são esperados |
| 03.5 | Netlist flat abaixo do core | `report_qor`: "Hierarchical Cell Count: 1" (é o `core_i`, cv32e40p_core; tudo abaixo dele foi desfeito) e `grep -c '^module' runs/<pasta>/outputs/*_syn.v` = 2 (depois do bloco 3.5). Ao relatar, dizer "flat abaixo do core_i" |
| 03.6 | Nenhuma célula proibida por nós | o `03_synth.tcl` não tem `set_dont_use`; uma célula de exemplo, como a `OR2X1_HVT`, não está marcada: `get_attribute [get_lib_cells */OR2X1_HVT] dont_use` dá `false` (uma resposta por corner da biblioteca) |
| 03.7 | RTL e netlist equivalentes | Formality (`tool_data/fm/fm.tcl`, com a netlist desta rodada): "Verification SUCCEEDED"; o script para com erro se não passar. Ler e anotar o bloco "Auto Setup Summary" do `status.rpt` (as premissas em que o resultado vale) |
| 03.8 | Números da síntese registrados | área, número de células, potência do tt (estimativa, sem atividade real) |
| 03.9 | Clock gating conforme a decisão registrada | estudo E06 |

### Resultado da rodada `pnr_hvt_20261117-170523` (17/11/2026)

| Critério | Situação |
|---|---|
| 02.1 a 02.5 | cumpridos |
| 02.6 | derate ±5 % e incerteza 0,30 / 0,10 ns em uso; registrar no estudo E08 |
| 03.1 | não passa: ss −1,287 ns e tt −0,130 ns (entradas e saídas; registrador → registrador fecha nos três). Estudo E04 |
| 03.2 | relatado: ff −0,003 ns (1 caminho: `alu_div_i/Cnt_DP_reg[0]` ligado nele mesmo; o dado chega em 0,08 ns e o exigido é 0,10 de incerteza − 0,02 de hold da biblioteca = 0,08), ss +0,229, tt +0,097. Explicar no E07 |
| 03.3 | relatado e explicado: 1340 redes únicas no ss, todas de lógica comum (nenhuma de clock ou reset), ligadas em células de força pequena (limite de 8, 16 ou 32 fF). Zero cobrado no 06.4; proposta ao professor |
| 03.4 | entrada → saída: ss −0,14 ns (6 caminhos). Estudo E04 |
| 03.5 | cumprido: `Hierarchical Cell Count: 1` e `grep -c '^module'` = 2 (18/11) |
| 03.6 | cumprido: `dont_use` da `OR2X1_HVT` = `false` (18/11) |
| 03.7 | cumprido: SUCCEEDED (2243 pontos, 0 falhas). Ponto sem par `aligner_ready_q_reg`: registrador sem carga removido pela síntese (`report_transformed_registers`: `ulr`). FM-399: 188 redes de sinais da FPU/PULP desligados e pinos sem uso (18/11) |
| 03.8 | registrado: 51.644 µm², 14.759 células, potência (estimativa) ss 42,3 / tt 51,1 / ff 72,0 mW |
| 03.9 | cumprido: 1 clock gate na netlist, o do RTL (`sleep_unit_i/core_clock_gate_i/u_icg`, `CGLPPRX2_HVT`) |

### Resultado da rodada `pnr_hvt_20261210-130417` (10/12/2026, `49b8947`)

SDC com atrasos de E/S a 20 % (ADR-007, 02/12) e carga de saída de 1 fF
(ADR-007, 10/12, R18). Rodada da Alanna.

| Critério | Situação |
|---|---|
| 03.1 | **cumprido:** setup ss +0.148772, tt +2.008837, ff +3.804118 ns, NVE 0 nos três. Pior caminho ss: `alu_operand_b_ex_o_reg[4]` → `instr_addr_o[25]` (registrador → saída), +0.15 ns. Registrador → registrador mais justo visto no ss: +0.18 ns (`pc_q_reg[30]`), acompanhar no 06 |
| 03.2 | relatado e explicado: ff −0.002545 ns (1 caminho: `alu_div_i/Cnt_DP_reg[0]` ligado nele mesmo, o mesmo caso de 17/11), ss +0.231371, tt +0.098625. Chegada 0.08 = exigido 0.10 de incerteza − 0.02 de hold da biblioteca; sem a incerteza a folga seria de cerca de +0.10 (E07) |
| 03.3 | relatado: 1351 redes no `report_qor` (igual ao maior número de `max_capacitance` por cenário). Por cenário (ss / tt / ff): transição 528 / 371 / 46, capacitância 1351 / 1302 / 1222; excesso no ss: 16 redes até 0,1 fF, 684 entre 0,1 e 10 fF, 651 acima de 10 fF. Causa: fanout alto (as 5 piores alimentam 33 a 74 entradas), sem árvore de buffers antes do placement. Na rodada de 09/12 (5 fF) eram 1438. Relatado e explicado; zero cobrado no 06.4 (E03) |
| 03.4 | cumprido: 0 VIOLATED em `03_timing_in2out.rpt`; menor folga 3.80 ns |
| 03.5 | cumprido: `Hierarchical Cell Count: 1` e `grep -c '^module'` = 2 |
| 03.6 | sem mudança no `03_synth.tcl` desde a conferência de 18/11 |
| 03.7 | cumprido: Formality `fm_hvt_20261210-131921`, SUCCEEDED, 2243 pontos (113 portas, 2129 flip-flops, 1 latch), 0 falhas. Avisos de `synopsys_auto_setup` e de interpretação do RTL, como nas rodadas anteriores |
| 03.8 | registrado: área 47741.458688, 12626 células (10496 combinacionais, 2130 sequenciais); potência tt (estimativa, sem atividade real) 5.11e+10 pW = 51,1 mW: interna 3.86e+08, chaveamento 5.03e+10, vazamento 4.32e+08 pW (unidade pelo `report_units`) |
| 03.9 | cumprido: 1 `CGLPPRX2_HVT` na netlist, o do RTL |

### Resultado das etapas 04 e 05 na rodada `pnr_hvt_20261210-130417` (10/12/2026)

Rodadas pela Alanna, bloco a bloco (o Apolonio confere depois). Bloco
`cv32e40p_top_fp`.

| Critério | Situação |
|---|---|
| 04.1 | cumprido: `Initializing floorplan completed.`, sem `Error` |
| 04.2 | cumprido: utilização 70.09 %, core 68112.625 µm², 156 rows de 1.67 µm (site `unit`, 0.15 µm) |
| 04.3 | cumprido: `Number of block ports: 379`, `Number of pins created: 379` |
| 05.1 | cumprido: VDD e VSS com 0 fios e 0 vias soltos. As 12626 células aparecem como "floating" porque ainda não têm posição: conferido no 06.2 |
| 05.2 | cumprido: `check_pg_drc`: No errors found (inclui as 9345 vias criadas com `-drc no_check`) |
| 05.3 | pendente do E10: `Number of VDD Terminals: 0` (bloco sem pinos de alimentação) |

## Etapa 04 — floorplan

| # | Critério | Como conferir |
|---|---|---|
| 04.1 | Floorplan criado sem erro | log do bloco 4.2 sem `Error` |
| 04.2 | Utilização planejada | `report_design -floorplan`: anotar utilização, tamanho do core e número de rows; a utilização alvo é conferida com a área da síntese |
| 04.3 | Todos os pinos posicionados | número de pinos do `place_pins` igual ao número de portas do bloco |

## Etapa 05 — rede de alimentação

| # | Critério | Como conferir |
|---|---|---|
| 05.1 | Rede ligada | `check_pg_connectivity`: 0 fios soltos em VDD e VSS |
| 05.2 | Rede sem erro de desenho | `check_pg_drc`: sem erros |
| 05.3 | Pinos de alimentação do bloco | estudo E10 (hoje o bloco não tem) |

## Etapa 06 — placement

| # | Critério | Como conferir |
|---|---|---|
| 06.1 | Todas as células encaixadas | `check_legality`: 0 violações |
| 06.2 | Alimentação ligada | `check_pg_connectivity`: 0 células e fios soltos |
| 06.3 | Setup nos três corners | WNS > −0,01 ns (`report_qor -summary`) |
| 06.4 | Violações elétricas corrigidas pela ferramenta nos três corners: zero, ou um resíduo pequeno relatado e explicado (cada rede, quem dirige, excesso), sem correção à mão (R11, R19). O resíduo tem que zerar nas etapas seguintes (CTS e roteamento) | `rpt/06_violacoes_eletricas.rpt` |
| 06.5 | Congestão aceitável | `report_congestion -rerun_global_router`: relatar o overflow e os hot spots. Limite decidido pela dupla (ADR-018): sem hot spots de M4 para cima; o teste real é o roteamento do 08 sem DRC |

### Resultado da etapa 06 na rodada `pnr_hvt_20261210-130417` (10/12/2026, experimento)

Rodada pela Alanna, bloco a bloco, **antes** de o professor definir o limite
de congestionamento (06.5): experimento para medir o 06.4 (E03) e o setup
com fios reais. Bloco `cv32e40p_top_place`; experimento de `final_opto`
repetido em `cv32e40p_top_place_drc`.

| Critério | Situação |
|---|---|
| 06.1 | cumprido: `check_legality`: TOTAL 0 Violations (os 32 ZRT-763 de sobreposição eram de uma etapa intermediária do 6.2) |
| 06.2 | cumprido: 0 células, 0 fios e 0 vias soltos em VDD e VSS (13480 células) |
| 06.3 | cumprido: setup ss +0.369653, tt +2.324160, ff +3.848063, NVE 0. Hold ff −0.003601 (1) |
| 06.4 | **cumprido com resíduo (R19)**: transição 0; capacitância 7 redes no ss (0 no tt e no ff), excesso de 0.00 a 0.36 fF, 5 delas em árvores de buffer da ferramenta (`HFSNET`). Repetir o `final_opto` (experimento) deixou 3, duas delas novas (até 0.11 fF): não converge para zero. Pergunta ao professor (E03, R18) |
| 06.5 | cumprido (critério da dupla, ADR-018): hot spot 0 de M4 para cima; `report_congestion -rerun_global_router` (no `_place_drc`): overflow total 462, máximo 4, 622 GRCs (1.19 %); horizontal 1.97 % (M1), vertical 0.40 % (M2); hot spot 0 de M4 para cima. Limite a definir com o professor |

## Etapa 07 — árvore de clock (CTS)

Antes desta etapa: estudo E09 (restrições da árvore) concluído.

| # | Critério | Como conferir |
|---|---|---|
| 07.1 | Setup **e hold** nos três corners | WNS > −0,01 ns em setup e em hold (`report_qor -summary`) |
| 07.2 | Árvore dentro das restrições | `report_clock_qor`: skew (global e local), latência e transição máxima no clock, nos valores do estudo E09 |
| 07.3 | Violações elétricas zero | `rpt/07_violacoes_eletricas.rpt` |
| 07.4 | Custo do hold registrado | número e área das células de atraso inseridas |

### Resultado da etapa 07 na rodada `pnr_hvt_20261210-130417` (10/12/2026)

Rodada pela Alanna (SSH), bloco a bloco, com o `07_cts.tcl` como está
(`clock_opt` sem restrições de árvore; linha de base do E09). Bloco
`cv32e40p_top_cts`.

| Critério | Situação |
|---|---|
| 07.1 | **cumprido:** setup ss +0.493433 / tt +2.487467 / ff +3.975703; hold ff +0.016427 / ss +0.192962 / tt +0.093973 (NVE 0 em todos) |
| 07.2 | linha de base, sem limite definido (E09): 2129 sinks, 4 níveis, 53 repetidores (260.24 µm²); latência máxima ss 0.50 / tt 0.28 / ff 0.15 ns; skew global ss 0.19 / tt 0.08 / ff 0.07 ns; 0 violações de transição e de capacitância no clock; 10516.92 µm de fio |
| 07.3 | resíduo (R19): 1 rede no ss, `copt_gre_net_28873`, 16.10 / 16 fF; transição 0. Era 7 no 06; tem que zerar no 08 |
| 07.4 | 13611 células (+131 em relação ao 06): buffers 1118 → 1252 (+134, dos quais 53 são da árvore), inversores 885 → 878; área 50688.51 → 50616.08 (a otimização do `clock_opt` também recuperou área). A conta separa a árvore (53) do resto (+81 buffers de hold e de otimização), sem distinguir os dois |

## Etapa 08 — roteamento

Antes desta etapa: estudo E10 (antena e demais verificações) concluído.

| # | Critério | Como conferir |
|---|---|---|
| 08.1 | Nenhuma rede aberta ou em curto | `check_routes` |
| 08.2 | Setup e hold nos três corners | WNS > −0,01 ns. Se for preciso repetir o `route_opt`, anotar quantas vezes e parar se não melhorar |
| 08.3 | DRC oficial (ICV) zero | tabela do `signoff_check_drc`. Cada violação que sobrar tem estudo próprio (erros concentrados numa célula: estudo E05) |
| 08.4 | Violações elétricas zero | `rpt/08_violacoes_eletricas.rpt` |

## Etapa 09 — acabamento e entregáveis

| # | Critério | Como conferir |
|---|---|---|
| 09.1 | DRC oficial com todas as camadas zero | `signoff_check_drc -check_all_runset_layers true`: 0 violações, 0 regras não executadas |
| 09.2 | LVS da ferramenta limpo | `rpt/09_check_lvs.rpt`: 0 curtos, 0 abertos, 0 pinos flutuando |
| 09.3 | LVS do IC Validator limpo | estudo E10 (ainda não está no fluxo) |
| 09.4 | Antena e densidade | estudo E10 (ainda não está no fluxo) |
| 09.5 | Formality pós-layout | netlist do 09 contra o RTL: SUCCEEDED |
| 09.6 | Timing final nos três corners | setup e hold com WNS > −0,01 ns |

## Antes de enviar ao professor

Copiar esta lista na mensagem de registro (ou no estudo) e marcar:

- [ ] Todos os critérios da etapa passaram, ou os que não passaram estão
      explicados com estudo, proposta e plano.
- [ ] Os números vêm de uma rodada nossa (pasta e hash do git anotados),
      rodada bloco a bloco.
- [ ] Os três corners aparecem em todos os números de timing.
- [ ] Sei explicar cada linha de cada relatório mostrado.
- [ ] Nenhuma decisão avançada sem a pergunta ao professor (método, seção 3).
- [ ] Rodou: ____  Acompanhou e conferiu: ____
