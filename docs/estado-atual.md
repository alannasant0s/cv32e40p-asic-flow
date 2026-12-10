# Estado atual

Autores: Alanna Santos e Apolonio Neto. Projeto da dupla na residência CI Expert,
polo UFCG (trilha de Physical Design), 2026.

**Leia isto primeiro ao retomar o trabalho** (pessoa ou IA). Atualize no fim de
cada sessão, no mesmo commit das mudanças.

Última atualização: 2026-12-10.

## Mudança de 2026-12-10: carga de saída do SDC (5 → 1 fF)

- Decisão da dupla, seguindo a sugestão do professor em 04/12 (R18, relato
  de memória da Alanna, a confirmar com ele): `OUT_LOAD` (`set_load` em
  todas as saídas) de 5 para 1. Unidade da biblioteca: fF (`report_units`
  na rodada `pnr_hvt_20261209-110607`). Registro na ADR-007.
- Mantido: nenhum `set_max_capacitance`. Um limite mais apertado aumentaria
  as violações elétricas enquanto a síntese parar no `logic_opto` (E03).
- Conferido no histórico: o Apolonio mudou no SDC só os quatro atrasos de
  E/S (`c193d9d`). Incerteza, transições e carga **não vêm do SDC do
  upstream**: entraram no nosso primeiro commit (`f6d6c74`), sem fonte.
- Motivo esperado: no pior caminho de setup ss da rodada de 09/12, a última
  célula antes de `instr_addr_o[4]` é uma `OA22X1_HVT` (0,44 ns), que
  dirige a carga de saída. O efeito real sai da rodada nova.

### Rodada `pnr_hvt_20261210-130417` (Alanna, hash `49b8947`)

Rodada 01→03 com `OUT_LOAD 1`, em segundo plano (`run_01_a_03.tcl`): 0
linhas `Error` no log.

| Item | 09/12 (5 fF) | 10/12 (1 fF) |
|---|---|---|
| Setup ss / tt / ff | −0.021745 (1) / +1.901988 / +3.804988 | **+0.148772 (0)** / +2.008837 / +3.804118 |
| Hold ff / ss / tt | −0.003303 (1) / +0.227829 / +0.096673 | −0.002545 (1) / +0.231371 / +0.098625 |
| Nets with DRC Violations | 1438 | 1351 |
| Cell Area | 47453.767680 | 47741.458688 |

- **03.1 cumprido:** WNS de setup > −0,010 ns nos três corners
  (`report_qor -summary -significant_digits 6`).
- Pior caminho de setup ss: `alu_operand_b_ex_o_reg[4]` → `instr_addr_o[25]`,
  folga +0.15 ns (registrador → saída, decisão de desvio → endereço da
  instrução). O `instr_addr_o[4]` passou de −0.02 para +0.20 ns; a
  `OA22X1_HVT` que dirige essa saída foi de 0.44 para 0.31 ns.
- Folga registrador → registrador mais justa vista no ss: +0.18 ns
  (até `if_stage_i/aligner_i/pc_q_reg[30]`). Acompanhar no 06: sem fios
  reais ainda.
- Hold ff −0.002545 ns (NVE 1): relatar e explicar (03.2, E07).
- **03.7 cumprido:** Formality `fm_hvt_20261210-131921`, Verification
  SUCCEEDED, 2243 pontos, 0 falhas (`synopsys_auto_setup` habilitado).
- 03.4, 03.5 e 03.9 cumpridos; 03.2 e 03.3 relatados; 03.8 registrado
  (potência tt 51,1 mW). Detalhes em `docs/criterios-aceite.md`.
- Falta para aceitar a síntese: a dupla revisar os números juntos e
  explicar o hold do ff (E07) e as 1351 redes (E03) na entrega. Depois,
  floorplan (`04`).

## Auditoria do repositório (2026-12-09)

- O Apolonio compartilhou um print da rodada `pnr_hvt_20261202-155914`, que
  chegou ao CTS. O print mostra `report_qor`: setup ff +3,82 ns, ss +0,49 ns,
  tt +2,15 ns, com NVE zero nos três corners. Esses valores passam o limite
  de setup WNS > −0,01 ns, sujeitos à conferência do relatório completo e da
  configuração usada nessa rodada.
- No hold, o print mostra ss +0,23 ns e tt +0,10 ns; ff aparece como −0,00 ns
  com NVE 1. A saída está arredondada e não permite confirmar o critério de
  WNS > −0,01 ns com três casas decimais. Conferir o `report_qor` com
  `-significant_digits 3` e o relatório detalhado de hold do ff.
- O resumo mostra 8 redes com DRC violations. O `check_pg_drc` sem erros no
  mesmo print é uma verificação de DRC da rede de alimentação e não basta para
  confirmar o critério 07.3 de zero violações elétricas. Conferir o relatório
  detalhado de violações elétricas da etapa 07.
- Os relatórios brutos não estão neste clone; por enquanto, a evidência desta
  rodada é o print recebido. Ainda é necessário conferir o hash/configuração
  usado, os relatórios completos e os critérios 07.1 a 07.4 antes de marcar
  CTS como aceita. O resultado de CTS também não substitui a verificação de
  timing nas etapas posteriores de roteamento e sign-off.

## Onde estamos

### Rodada atual de síntese (2026-12-09)

Rodada `pnr_hvt_20261209-110607`, executada pela Alanna no servidor. O hash do
Git usado ainda precisa ser anotado (`TODO(verify)`).

- Blocos 3.3–3.5 executados. Área total reportada: 47453.767680; 12471 células
  (10341 combinacionais e 2130 sequenciais). A netlist tem 2 módulos e contém
  o clock gate do RTL (`sleep_unit_i/core_clock_gate_i/u_icg`,
  `CGLPPRX2_HVT`).
- QoR de seis dígitos: setup ff +3.804988 ns, ss −0.021745 ns (NVE 1), tt
  +1.901988 ns; hold ff −0.003303 ns (NVE 1), ss +0.227829 ns, tt +0.096673 ns.
  Há 1438 nets com DRC violations no resumo. Setup ss não atende ao critério
  03.1; não avançar ao floorplan.
- O pior caminho de setup ss apresentado termina em `instr_addr_o[4]`: chegada
  6.12 ns, requerido 6.10 ns, slack −0.02 ns no report arredondado. O trecho
  mostra `alu_operand_b_ex_o_reg[4]` no início do caminho e atraso externo de
  saída de 1.60 ns. Estudar E04 antes de considerar qualquer mudança no SDC.
- O pior caminho de hold ff é `alu_div_i/Cnt_DP_reg[0]` para ele mesmo, via
  `AO21X1_HVT`; o report de timing arredonda o slack para −0.00 ns, enquanto o
  QoR registra −0.003303 ns. Relatar e explicar conforme 03.2/E07.
- Formality da rodada `fm_hvt_20261209-125811`: **Verification SUCCEEDED**,
  2243 pontos aprovados e zero falhas. O `status.rpt` registra `synopsys_auto_setup`
  habilitado e as premissas do Auto Setup Summary; também alerta que houve
  mensagens de interpretação do RTL, que ainda precisam ser identificadas no
  log completo.
- `write_sdc` avisou que multiply cell/net derates não são exportados no SDC.
  Registrar essa limitação ao usar o arquivo exportado.
- Ainda falta analisar os detalhes por corner dos relatórios de violações
  elétricas, caminhos entrada→saída, potência e clock gating, e registrar o
  Auto Setup Summary junto aos demais dados da rodada.

- **Alanna, leia: mudanças de 2026-12-02/03 (Apolonio).**
  1. **Atrasos de E/S do SDC mudaram** (decisão da dupla, ADR-007 em
     `docs/decisions.md`): `in_delay_irq` 50 % → 20 %, `in_delay_obi`
     80 % → 20 %, `out_delay_obi` 60 % → 20 %, `out_delay_other` 60 % → 20 %.
     Valores escolhidos a dedo pela dupla (escolha própria), sem estudo
     nem fonte primária por enquanto.
  2. **Comentários removidos dos scripts** para deixar só o código:
     `tool_data/fc/*.tcl`, `tool_data/fm/fm.tcl`, `tool_data/lint/lint.tcl`,
     `tool_data/vcs/Makefile`, `tool_data/vcs/dump.tcl`,
     `constraints/cv32e40p_baseline.sdc`, `rtl/cv32e40p_clock_gate_saed32.sv`,
     `scripts/fc/bloco.tcl`, `scripts/fc/drc_por_celula.tcl`. A lógica não
     mudou. Ficaram: as marcas `### BLOCO x.y` (usadas pelo `bloco 1.2`), as
     linhas `# CONFERIR`/`# PRINT`, o aviso de licença do SDC e os `##` do
     Makefile. As explicações antigas continuam no histórico do Git:
     `git show 95fe6fb:<arquivo>`. O `scripts/docs/gera_passo_a_passo.py`
     usava esses comentários; se for rodado de novo, o passo a passo sai mais
     curto.
  3. **Os scripts leem a PDK por links simbólicos** (decisão da dupla,
     ADR-016): `tech/`, `db/` e `lef/` na raiz do clone. Antes de rodar o
     fluxo, crie os links uma vez no seu clone, no servidor:
     `DRY=1 local/setup_pdk_links.sh local/lista_pdk.txt` (confira a saída) e
     depois sem o `DRY=1`; `find . -xtype l` não pode imprimir nada. O script e
     a lista não estão no Git: o Apolonio passa por fora.

- **Reunião com o professor (2026-11-23):** os atrasos de entrada e saída do SDC (80 % e 60 %, do exemplo do OpenHW) **têm que ser refeitos e adequados ao PDK da SAED32** (R17, estudo E04). Os scripts ainda usam os valores antigos; a
  rodada de 17/11 vale como referência até a rodada nova.
- O repositório começa com os scripts do fluxo prontos (simulação, lint, NDM,
  síntese `01` a `03`, físico `04` a `09`, Formality), o método de trabalho, os
  critérios de aceite, as decisões vigentes e os estudos E01 a E10.
- **Primeira rodada da síntese executada pela Alanna (2026-11-17), ainda
  não aceita** (03.1 não passa; não é a entrega), rodada
  `pnr_hvt_20261117-170523` (registro em `docs/rodadas/`). Setup: ff +0,762,
  ss −1,287, tt −0,130 ns; registrador → registrador fecha nos três corners;
  violam caminhos de entrada e saída (E04). Hold ff −0,003 ns (incerteza de hold, E07).
  1340 redes com violação elétrica, relatadas e explicadas (E03; zero
  cobrado no 06). Critérios 02.1 a 02.5, 03.5, 03.6, 03.7 e 03.9 cumpridos; 03.3
  relatado e explicado; 03.1 não passa. **Formality: Verification SUCCEEDED**
  (`fm_hvt_20261117-200223`, 2243 pontos, 0 falhas). O registrador do RTL sem par na netlist
  (`aligner_ready_q`) não tinha carga e foi removido pela síntese.
- **Simulação do RTL passou (Alanna, 2026-11-18, `15f9a5c`):** "Hello World"
  e `EXIT SUCCESS` em 360 ns (`docs/sim-vcs.md`). Avisos só do testbench e o
  `RT-NCMUCS` já conhecido.
- **Lint passou (Alanna, 2026-11-18, `lint_20261118-150448`):** 0 latches,
  2613 bits de flip-flop; 2 errors, 228 warnings e 28 infos, iguais à
  referência tipo a tipo, todos justificados (`docs/lint.md`). Etapa 2
  concluída.
- **Etapa 0 concluída pela Alanna (2026-11-17):** clone na conta dela, submódulo
  em `cv32e40p_v1.8.3`, hook ativo, filelist de síntese gerada (33 arquivos,
  clock gate da SAED32). Falta a etapa 0 do Apolônio: clonar o repositório
  novo (público; o token só é necessário para dar push) e reproduzir a rodada.
- Nenhum número de resultado vale até a dupla rodar e conferir com os critérios.
- Os scripts foram validados de ponta a ponta em 2026-11-17 (NDM, `01` a
  `03` e Formality, numa pasta separada): rodam sem erro, o `report_pvt` dá
  "no PVT mismatches" nos três corners, os relatórios saem nos três corners,
  sobra só o clock gate do RTL e o Formality passa. Essa validação prova que
  os scripts funcionam; os números dela não são resultado da dupla.
- Entrega mais próxima: **síntese lógica do processador RISC-V CV32E40P**
  (HVT, 8 ns, três corners) **até o fim de novembro de 2026**
  (`docs/requisitos-professor.md`).

## Próximo passo

0. **Rodada nova com `OUT_LOAD 1`:** `git pull` no servidor e anotar o hash;
   rodar 01→03 numa pasta nova e depois o Formality; comparar com a
   `pnr_hvt_20261209-110607` (`report_qor -summary -significant_digits 6` e
   `report_timing -scenarios func_ss -to [get_ports instr_addr_o[4]]`). Se o
   setup ss passar do critério 03.1, seguir com os itens abaixo nessa rodada
   nova. Se não passar, não mexer em mais nada no SDC: estudar E04.
1. Conferir e registrar, na rodada `pnr_hvt_20261209-110607`, os relatórios
   detalhados `03_violacoes_eletricas.rpt`, `03_timing_in2out.rpt`,
   `03_power_tt.rpt` e `03_clock_gating.rpt`; explicar os resultados conforme
   os estudos E03, E04, E06 e E07.
2. Registrar o hash do Git do servidor e as mensagens de interpretação RTL do
   log da execução Formality `fm_hvt_20261209-125811`.
3. Não avançar ao floorplan enquanto setup ss estiver em −0.021745 ns, abaixo
   do critério 03.1. Qualquer alteração no atraso de saída exige estudo E04 e
   decisão da dupla.

Em paralelo:

`docs/plano-de-trabalho.md`, **etapa 1** (entender o processador: diagrama de
blocos, pipeline, interfaces OBI, interrupções; estudo E04, passos 1 e 2). A pergunta dos atrasos de E/S já foi enviada
(18/11); resposta em 19/11: o professor marcou reunião para segunda, 23/11, para esclarecer as perguntas.

Para rodar a síntese linha por linha: `docs/passo-a-passo-sintese.md` (gerado
dos scripts por `scripts/docs/gera_passo_a_passo.py`; mudou um script, gere de novo).

Etapa 0, para quem ainda não fez:

```bash
git clone --recurse-submodules https://github.com/alannasant0s/cv32e40p-asic-flow.git
cd cv32e40p-asic-flow
git config core.hooksPath .githooks
source /Tools/synopsys-scripts/snps.sh
scripts/gen_filelist.sh --synthesis
```

Depois: etapas 1 (entender o processador) a 6 (entrega da síntese).

## Decisões em aberto

| Assunto | Situação | Onde |
|---|---|---|
| Corners (ss 0,95 V) | aplicado; a dupla prova no estudo E01 | ADR-006, E01 |
| Inserção automática de clock gating | desligada no `03` (bloco 3.0b, fonte: `man set_clock_gating_objects`); conferida na rodada de 17/11 (1 clock gate, o do RTL; 03.9 cumprido); falta entender a potência no E06 | ADR-009, E06 |
| Atrasos de E/S do SDC | professor (23/11): refazer e adequar ao PDK da SAED32 (R17); valores novos em estudo | ADR-007, E04 |
| Carga de saída e capacitância máxima | `set_load` 5 → 1 fF (10/12, R18); confirmar com o professor o valor e o que ele quis dizer sobre a capacitância máxima | ADR-007, R18 |
| Violações elétricas na síntese | proposta (relatar na síntese, zero no 06; critérios 03.3 e 06.4) enviada em 18/11; resposta em 19/11: o professor marcou reunião para segunda, 23/11, para esclarecer as perguntas | E03 |
| Margens (derate, incerteza) | medir e perguntar ao professor | ADR-008, E08 |
| TIEH/TIEL liberadas no `03` | levar como pergunta ao professor | ADR-010 |
| Potência nos três corners | feito (18/11): ss 42,3 / tt 51,1 / ff 72,0 mW; entender o vazamento alto e a interna negativa no ff | ADR-006, E06 |
| Relatórios e logs no Git | decidir se as rodadas oficiais entram (permitido pelo professor) | ADR-015 |
| Restrições da árvore de clock | estudar antes do `07` | E09 |
| Antena, densidade, LVS, pinos de alimentação | estudar antes do `08` | E10 |

## Perguntas ao professor (com dados e alternativas)

Enviadas em 2026-11-18; resposta em 19/11: o professor marcou reunião para segunda, 23/11, para esclarecer as perguntas:

1. Atrasos de E/S: que ambiente supor para a memória e o barramento (E04).
2. Onde termina a síntese lógica diante das violações elétricas (E03).

A levar depois, se ele não comentar:

3. Margens adequadas para síntese e sign-off (E08).
4. Liberar TIEH/TIEL na síntese (ADR-010).

## Repositório

- Este repositório começou em 2026-11-14, limpo, e é público desde
  2026-11-18 (portfólio), com o acordo do professor e dos dois autores. Por
  isso nada do PDK, nem nome do professor, logins ou nome do servidor.
- Commits com o e-mail "noreply" do GitHub (`git config user.email`).
- O hook de pre-commit barra arquivos do PDK e, se existir o arquivo local
  `.git/info/padroes-proibidos` (uma expressão regular por linha, fora do
  Git), também conteúdo proibido (nome do servidor, servidor de licença,
  logins). Cada autor cria o seu.
- Licença: Apache 2.0 para os arquivos dos autores; Solderpad para o RTL, o SDC
  derivado e as figuras do OpenHW (`NOTICE`).

## Como manter este arquivo

No fim de cada sessão: atualizar "Onde estamos", "Próximo passo" e "Decisões em
aberto"; registrar erro novo em `docs/erros-conhecidos.md`; decisão nova em
`docs/decisions.md`.
