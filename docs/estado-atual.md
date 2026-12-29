# Estado atual

Autores: Alanna Santos e Apolonio Neto. Projeto da dupla na residência CI Expert,
polo UFCG (trilha de Physical Design), 2026.

**Leia isto primeiro ao retomar o trabalho** (pessoa ou IA). Atualize no fim de
cada sessão, no mesmo commit das mudanças.

Última atualização: 2026-12-29.

## Onde estamos

**A rodada atual, `pnr_hvt_20261210-130417`, vai da síntese (`03`) à árvore de
clock (`07`).** O roteamento (`08`) é o próximo passo. Hash `49b8947`, registro
em `docs/rodadas/pnr_hvt_20261210-130417.md`. Falta a revisão da dupla para
marcar a síntese como aceita (próximo passo 1).

Folgas depois da árvore de clock, em ns (as redes de dados ainda não foram
roteadas, então os valores podem mudar no `08`):

| Corner | Setup | Hold |
|---|---|---|
| ss | +0.493433 | +0.192962 |
| tt | +2.487467 | +0.093973 |
| ff | +3.975703 | +0.016427 |

Skew global de até 0.19 ns (ss) e 1 rede com excesso de capacitância
(0.10 fF). As etapas `04` a `07` estão detalhadas em "Próximo passo".

### Síntese (`03`)

| Item | Valor | Critério |
|---|---|---|
| Setup ss / tt / ff | +0.148772 / +2.008837 / +3.804118 ns, NVE 0 | 03.1 cumprido |
| Hold ff / ss / tt | −0.002545 (1) / +0.231371 / +0.098625 ns | 03.2 relatado e explicado (E07) |
| Violações elétricas (capacitância ss / tt / ff) | 1351 / 1302 / 1222 redes | 03.3 relatado e explicado (E03; zero no 06) |
| Entrada → saída | 0 violações, menor folga 3.80 ns | 03.4 cumprido |
| Formality | SUCCEEDED, 2243 pontos, 0 falhas | 03.7 cumprido |
| Área, células, potência tt | 47741.46, 12626, 51,1 mW (estimativa) | 03.8 registrado |

Leitura dos números:

- O pior caminho de setup é registrador → saída: `alu_operand_b_ex_o_reg[4]`
  → `instr_addr_o[25]` (+0.15 ns no ss). É a decisão de desvio na ALU que
  escolhe, no mesmo ciclo, o endereço da próxima instrução
  (`cv32e40p_if_stage.sv`, `cv32e40p_prefetch_controller.sv`).
- O registrador → registrador mais justo visto no ss tem +0.18 ns
  (`if_stage_i/aligner_i/pc_q_reg[30]`). A síntese ainda não tem fios
  reais: acompanhar no 06.
- O hold do ff (−0.0025 ns, `alu_div_i/Cnt_DP_reg[0]` ligado nele mesmo)
  está dentro do limite de −0,01 ns. Vem inteiro da incerteza de hold de
  0.10 ns: sem ela, a folga seria de cerca de +0.10 ns. Corrigido de verdade
  no 07 (E07).
- Violações elétricas: das 1351 do ss, só 16 passam do limite por até
  0,1 fF; 651 passam por mais de 10 fF. As piores são sinais de controle
  com fanout de 33 a 74 (por exemplo `pc_set`, `useincr_addr_ex`): falta
  árvore de buffers, que o `initial_drc` monta no 06. **O critério 06.4
  (zero no placement) é o teste decisivo** da proposta do E03, e o professor
  pode questionar o número na síntese (R11).
- O que fez o setup fechar: a carga de saída do SDC passou de 5 para 1 fF
  (R18, ADR-007). A `OA22X1_HVT` que dirige `instr_addr_o[4]` foi de 0.44
  para 0.31 ns; na rodada de 09/12 (5 fF) o ss estava em −0.021745 ns.

O que ainda está **sem fonte** no SDC (ADR-007, E04, E08): os atrasos de E/S
a 20 % (o professor pediu para refazê-los pelo PDK, R17), a incerteza do
clock, as transições e a carga de saída. A síntese fecha, mas a justificativa
dessas premissas ainda falta e o professor pode perguntar por ela.

## Próximo passo

1. **Revisão da síntese pela dupla (pendente).** Ler `docs/criterios-aceite.md`
   (rodada `pnr_hvt_20261210-130417`), o E07 e o E03 (leituras de 10/12,
   conclusões em rascunho). Os dois explicam, sem ler: o pior caminho de
   setup, o hold do ff e as 1351 redes. Se concordarem, marcar a síntese como
   aceita.
   Relatório de entrega em rascunho: `docs/entrega-sintese.md` (completar os
   prints e a lista final).
2. **Professor:** ele não define os detalhes técnicos (R20, ADR-018); a
   dupla decide com estudo e rodada. Mostrar a ele os resultados (síntese e
   placement) e consultar sobre requisitos.
3. **Estudo E08 (incerteza):** a orientação de 10/12 é usar uma incerteza
   folgada. Medir sem mudar o SDC (experimento no E08) antes de decidir.
4. **Floorplan (`04`) e alimentação (`05`): feitos (10/12)** pela Alanna, a
   pedido do Apolonio, sobre a rodada `pnr_hvt_20261210-130417`; critérios
   04.1 a 04.3, 05.1 e 05.2 cumpridos (05.3 depende do E10). Ele confere
   depois.
5. **Placement (`06`) (10/12):** setup ss +0.369653 (melhor que na
   síntese); 06.1, 06.2 e 06.3 cumpridos; 06.4 cumprido com resíduo (R19):
   de 1351 para 7 violações de capacitância (até 0.36 fF), a conferir que
   zeram no 07/08. Congestionamento 1.19 % de GRCs com overflow, hot spot 0
   (06.5 cumprido pelo critério da dupla).
6. **CTS (`07`) (10/12):** sem restrições de árvore (o projeto base não
   tem; linha de base do E09). **Setup e hold passam nos três corners**
   (ss +0.493433 / hold ff +0.016427); skew global máx. 0.19 ns (ss); 1
   violação de capacitância residual (0.10 fF). ADR-019 proposta: manter o
   CTS assim.
7. **Próximo: roteamento (`08`) como linha de base do E10**, igual ao CTS
   (ADR-018): no terminal SSH, `source scripts/fc/bloco.tcl`,
   `abrir pnr_hvt_20261210-130417 cv32e40p_top_cts` e
   `redirect -tee $RPT_DIR/08_1.log {bloco 8.1}` (depois 8.2 e 8.3 do mesmo
   jeito). Parar antes do 8.4 (DRC oficial do ICV), trazer a pasta `rpt/`
   com `scp` e analisar. O E10 (antena, densidade, LVS, pinos de
   alimentação) estuda o que o DRC acusar. Em paralelo, o **E04** (atrasos
   de E/S pelo PDK, R17): é a premissa mais fraca do SDC.
8. **Confirmar as ADRs propostas:** ADR-018 (Apolonio) e ADR-019 (os dois).

Como trabalhar no servidor (10/12): `fc_shell` no terminal SSH do VS Code,
dentro do `tmux`; X2Go só para a GUI, com a outra sessão fechada e
"Discard All" ao sair. Relatórios para o Windows com `scp` (ver
`docs/erros-conhecidos.md`).

Para rodar a síntese linha por linha: `docs/passo-a-passo-sintese.md`. Para
rodar de uma vez: `fc_shell -file tool_data/fc/run_01_a_03.tcl > fc_hvt.log 2>&1`
(no terminal Linux, dentro do `tmux`) e depois o Formality.

## Histórico recente

- **2026-12-10:** carga de saída 5 → 1 fF (`49b8947`); rodada
  `pnr_hvt_20261210-130417` passa no 03.1. Regra de branches e PR
  (ADR-017). Floorplan e rede de alimentação na mesma rodada: 04 e 05
  cumpridos (core 68112.6 µm², 156 rows, 379 pinos; PG sem soltos e sem DRC).
  Placement e árvore de clock na mesma rodada: setup e hold passam nos três
  corners depois do `07`.
- **2026-12-09:** rodada `pnr_hvt_20261209-110607` (Alanna, SDC com E/S a
  20 % e carga de 5 fF): setup ss −0.021745 ns (1 caminho, até
  `instr_addr_o[4]`), hold ff −0.003303 ns, 1438 redes com violação
  elétrica; Formality `fm_hvt_20261209-125811` SUCCEEDED (2243 pontos).
  Substituída pela rodada de 10/12.
- **2026-12-02 (print do Apolonio):** rodada `pnr_hvt_20261202-155914`, até o
  CTS, com a versão dos scripts daquele dia. O print mostra setup ff +3,82,
  ss +0,49, tt +2,15 ns e hold ff −0,00 ns (NVE 1), 8 redes com violação
  elétrica. Os relatórios brutos não estão no repositório e o hash não foi
  anotado: não vale como resultado aceito. O CTS será refeito depois do
  floorplan com o SDC atual.
- **2026-12-02/03 (Apolonio):** atrasos de E/S a 20 % (ADR-007), comentários
  tirados dos scripts (as explicações antigas: `git show 95fe6fb:<arquivo>`),
  PDK por links simbólicos (ADR-016: `local/setup_pdk_links.sh`, fora do Git).
- **2026-11-23:** reunião com o professor: atrasos de E/S a refazer pelo PDK
  da SAED32 (R17).
- **2026-11-18:** simulação do RTL e lint passaram (`docs/sim-vcs.md`,
  `docs/lint.md`).
- **2026-11-17:** primeira rodada da síntese, `pnr_hvt_20261117-170523`
  (atrasos de E/S do upstream, 80 % / 60 %): setup ss −1,287, tt −0,130 ns;
  registro em `docs/rodadas/`.

## Decisões em aberto

| Assunto | Situação | Onde |
|---|---|---|
| Atrasos de E/S do SDC | 20 % desde 02/12, sem fonte; o professor pediu valores pelo PDK da SAED32 (R17) | ADR-007, E04 |
| Carga de saída e capacitância máxima | `set_load` 1 fF desde 10/12 (R18); `set_max_capacitance` não usado (ideia de uma colega; testar só se o resíduo do 06 não zerar no 07/08) | ADR-007, E03 |
| Margens (derate, incerteza) | orientação de 10/12: incerteza folgada; medir no E08 e decidir com o professor | ADR-008, E08 |
| Violações elétricas | respondido (R19): poucas violações aceitas, a ferramenta ajusta; resíduo do 06 (7 redes) a zerar no 07/08 | E03 |
| Corners (ss 0,95 V) | aplicado; a dupla prova no estudo E01 | ADR-006, E01 |
| Inserção automática de clock gating | desligada no `03`; 1 clock gate, o do RTL (03.9); falta entender a potência no E06 | ADR-009, E06 |
| TIEH/TIEL liberadas no `03` | levar como pergunta ao professor | ADR-010 |
| Relatórios e logs no Git | decidir se as rodadas oficiais entram | ADR-015 |
| Proteção da `main` no GitHub | os hooks já aplicam a ADR-017; falta decidir se a Alanna ativa a proteção no GitHub | ADR-017 |
| Restrições da árvore de clock | linha de base feita sem restrições em 10/12; ADR-019 propõe manter assim | ADR-019, E09 |
| Antena, densidade, LVS, pinos de alimentação | estudar antes do `08` | E10 |

## Perguntas ao professor

O professor não define os detalhes técnicos (R20); a dupla decide com estudo
e rodada (ADR-018). Levar a ele os resultados e as dúvidas de requisito.

## Etapa 0, para quem ainda não fez

```bash
git clone --recurse-submodules https://github.com/alannasant0s/cv32e40p-asic-flow.git
cd cv32e40p-asic-flow
git config core.hooksPath .githooks
source /Tools/synopsys-scripts/snps.sh
scripts/gen_filelist.sh --synthesis
```

## Repositório

- Este repositório começou em 2026-11-14, limpo, e é público desde
  2026-11-18 (portfólio), com o acordo do professor e dos dois autores. Por
  isso nada do PDK, nem nome do professor, logins ou nome do servidor.
- Commits com o e-mail "noreply" do GitHub (`git config user.email`).
- A `main` só recebe o que a Alanna revisou (ADR-017): o Apolonio usa branch
  e pull request.
- O hook de pre-commit barra arquivos do PDK, commit na `main` de quem não é
  a Alanna e, se existir o arquivo local `.git/info/padroes-proibidos` (uma
  expressão regular por linha, fora do Git), conteúdo proibido (nome do
  servidor, servidor de licença, logins). O hook de pre-push barra push para
  a `main` de quem não é a Alanna.
- Licença: Apache 2.0 para os arquivos dos autores; Solderpad para o RTL, o SDC
  derivado e as figuras do OpenHW (`NOTICE`).

## Como manter este arquivo

No fim de cada sessão: atualizar "Onde estamos", "Próximo passo", "Histórico
recente" e "Decisões em aberto"; registrar erro novo em
`docs/erros-conhecidos.md`; decisão nova em `docs/decisions.md`.
