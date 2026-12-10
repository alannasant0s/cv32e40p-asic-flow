# Síntese lógica do processador RISC-V CV32E40P

Autores: Alanna Santos e Apolonio Neto. Residência CI Expert, polo UFCG,
trilha de Physical Design, 2026.

**Rascunho.** Completar os prints (marcados com `PRINT`) e a lista final
antes de enviar. Todo número abaixo vem da rodada `pnr_hvt_20261210-130417`
(scripts em `49b8947`), registrada em `docs/rodadas/`.

## 1. O que foi sintetizado

- Núcleo CV32E40P v1.8.3 (OpenHW Group), RV32IMC, sem as extensões PULP,
  sem FPU (`COREV_PULP=0, COREV_CLUSTER=0, FPU=0, ZFINX=0,
  NUM_MHPMCOUNTERS=1`). RTL do upstream sem alteração; nosso só o wrapper do
  clock gate para a SAED32 (`rtl/`).
- Biblioteca SAED32, família HVT. Clock de 8 ns (125 MHz, R6).
- Três corners, setup e hold em todos (R2): ss 0,95 V 125 °C (Cmax), tt
  1,05 V 25 °C (nominal), ff 1,16 V −40 °C (Cmin).
- Fusion Compiler, `compile_fusion` até `logic_opto`. Netlist flat abaixo do
  `core_i` (R8).

`PRINT`: diagrama de blocos do CV32E40P (OpenHW, citar a fonte) e a
hierarquia do `elaborate`.

## 2. Constraints (SDC) e premissas

| Item | Valor | Fonte / situação |
|---|---|---|
| Clock | 8 ns em `clk_i` | R6 |
| Atrasos de E/S | 20 % do período (OBI, IRQ de entrada, demais saídas); 10 % nas entradas quase estáticas; 25 % em IRQ de saída e `core_sleep_o` | escolha da dupla (ADR-007), **sem fonte**; proposta com o PDK em estudo (E04, R17) |
| Carga nas saídas | 1 fF | sugestão do professor em 04/12 (R18), a confirmar |
| Transição de entrada / do clock | 0,10 / 0,10 ns | sem fonte (E08) |
| Incerteza antes do CTS | setup 0,30 / hold 0,10 ns | sem fonte (E08) |
| Derate | +5 % tarde / −5 % cedo | sem fonte (E08) |
| Limites elétricos | os da biblioteca (sem `set_max_capacitance`) | ADR-007 |

`PRINT`: `report_clocks`, `report_pvt` ("no PVT mismatches" nos três),
`report_scenarios`.

## 3. Resultados

### Timing (`report_qor -summary -significant_digits 6`)

| Cenário | Setup WNS (ns) | NVE | Hold WNS (ns) | NVE |
|---|---|---|---|---|
| func_ss | +0.148772 | 0 | +0.231371 | 0 |
| func_tt | +2.008837 | 0 | +0.098625 | 0 |
| func_ff | +3.804118 | 0 | −0.002545 | 1 |

Critério do projeto: WNS > −0,01 ns (R10). **Setup cumpre nos três
corners.** O hold do ff está dentro do limite e é explicado abaixo.

`PRINT`: o `report_qor -summary` acima.

### Pior caminho de setup (ss)

`id_stage_i/alu_operand_b_ex_o_reg[4]` → `instr_addr_o[25]`, folga
+0.15 ns. É a decisão de desvio na ALU que escolhe, no mesmo ciclo, o
endereço da próxima instrução no barramento (`cv32e40p_if_stage.sv`,
`cv32e40p_prefetch_controller.sv`): o caminho mais longo do núcleo por
construção. Tempo exigido: 8,00 − 0,30 (incerteza) − 1,60 (atraso externo
de saída) = 6,10 ns; chegada 5,95 ns.

O caminho registrador → registrador mais justo visto no ss tem +0.18 ns
(`if_stage_i/aligner_i/pc_q_reg[30]`).

`PRINT`: `report_timing` de setup do ss, tt e ff.

### Hold do ff

Caminho `ex_stage_i/alu_i/alu_div_i/Cnt_DP_reg[0]` → ele mesmo (contador do
divisor, 2 células). Chegada 0,08 ns; exigido 0,10 (incerteza de hold) −
0,02 (hold do flip-flop) = 0,08 ns. Sem a incerteza, a folga seria de cerca
de +0,10 ns: a violação é a margem que o SDC reserva antes do CTS. Origem e
destino são o mesmo flip-flop, então a árvore de clock não cria skew entre
eles; o hold é corrigido no CTS (critério 07.1). Estudo E07.

`PRINT`: `report_timing -delay_type min` do ff.

### Violações elétricas

| Cenário | Capacitância | Transição |
|---|---|---|
| ss | 1351 | 528 |
| tt | 1302 | 371 |
| ff | 1222 | 46 |

No ss, 16 redes passam do limite por até 0,1 fF, 684 entre 0,1 e 10 fF e 651
por mais de 10 fF. As piores são sinais de controle com fanout de 33 a 74
(por exemplo `pc_set`, fanout 59, 78,69 fF para um limite de 16 fF). A
síntese para no `logic_opto`, antes do placement; as árvores de buffer são
montadas pelo `initial_drc`, no placement. **Proposta:** relatar e explicar
na síntese e exigir zero a partir do placement (critério 06.4), sem correção
à mão (R11). Estudo E03.

`PRINT`: o resumo de violações por cenário.

### Área, células e potência

| Item | Valor |
|---|---|
| Área de células | 47741.458688 µm² |
| Células | 12626 (10496 combinacionais, 2130 sequenciais) |
| Clock gates | 1, o do RTL (`CGLPPRX2_HVT`), inserção automática desligada (ADR-009) |
| Potência tt (estimativa, sem atividade real) | 51,1 mW (chaveamento 50,3; interna 0,386; vazamento 0,432 mW) |

`PRINT`: `report_area` e `report_power` do tt.

### Equivalência (Formality)

Verification SUCCEEDED: 2243 pontos (113 portas, 2129 flip-flops, 1 latch
do clock gate), 0 falhas. Resultado válido nas premissas do
`synopsys_auto_setup` (Auto Setup Summary do `status.rpt`).

`PRINT`: o bloco "Verification Results" do `status.rpt`.

## 4. Como chegamos aqui

| Rodada | SDC (E/S, carga) | Setup ss | Setup tt | Células |
|---|---|---|---|---|
| 17/11 | 80/60 % (upstream), 5 fF | −1,287 | −0,130 | 14.759 |
| 09/12 | 20 %, 5 fF | −0.021745 | +1.901988 | 12471 |
| 10/12 | 20 %, 1 fF | +0.148772 | +2.008837 | 12626 |

## 5. Pendências e perguntas

1. Atrasos de E/S: proposta com fonte no PDK (E04, R17).
2. Carga de saída de 1 fF e capacitância máxima (R18).
3. Violações elétricas: confirmar o zero a partir do placement (E03).
4. Margens: incerteza, derate e transições (E08).
5. TIEH/TIEL liberadas na síntese (ADR-010).

## Antes de enviar ao professor

- [ ] Todos os critérios da etapa passaram, ou os que não passaram estão
      explicados com estudo, proposta e plano.
- [ ] Os números vêm de uma rodada nossa (pasta e hash do git anotados),
      rodada bloco a bloco. (A rodada de 10/12 foi feita de uma vez, com os
      mesmos scripts conferidos bloco a bloco em 17/11 e 09/12: dizer isso
      ou refazer bloco a bloco.)
- [ ] Os três corners aparecem em todos os números de timing.
- [ ] Sei explicar cada linha de cada relatório mostrado.
- [ ] Nenhuma decisão avançada sem a pergunta ao professor.
- [ ] Rodou: Alanna Santos  Acompanhou e conferiu: ____
