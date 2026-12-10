# Decisões de projeto

Autores: Alanna Santos e Apolonio Neto. Projeto da dupla na residência CI Expert,
polo UFCG (trilha de Physical Design), 2026.

Registro das decisões que valem hoje (ADR, *architecture decision record*).
Uma entrada por decisão. Decisão nova recebe o próximo número livre.

**Os requisitos do projeto (`docs/requisitos-professor.md`) estão acima de
qualquer decisão daqui.** Uma decisão que contradiga um requisito está errada.

Campos de cada decisão:
- **Status:** `vigente`, `proposta` (aplicada, mas ainda não provada pela
  dupla), `em estudo` (aplicada provisoriamente; o estudo pode mudar),
  `pendente` (decidida, mas ainda não está nos scripts) ou `substituída por ADR-nnn`.
- **Fonte primária:** o documento que sustenta a decisão (databook, `man` da
  ferramenta, requisito do projeto). "O arquivo existe" não é fonte.
- **Estudo:** o arquivo em `docs/estudos/` com o experimento da dupla.
- **Nível:** júnior, ou avançada (só depois de perguntar ao professor; ver
  `docs/metodo-de-trabalho.md`).
- **Decidido por** e **Rascunhado com** (a ferramenta de IA que redigiu o
  texto, quando houver; ver `docs/ai-usage.md`).

---

## ADR-001: Ferramentas

- **Status:** vigente
- **Fonte primária:** requisito do projeto (só Fusion Compiler)
- **Nível:** requisito
- **Decidido por:** professor; registrado por Alanna Santos e Apolonio Neto
- **Rascunhado com:** Claude Code

| Etapa | Ferramenta |
|---|---|
| Simulação do RTL | VCS (`tool_data/vcs/`) |
| Lint | VC SpyGlass (`tool_data/lint/`) |
| Biblioteca (NDM) | Library Manager, `lm_shell` (`tool_data/fc/create_ndm.tcl`) |
| Síntese, floorplan, PG, placement, CTS, roteamento | Fusion Compiler, `fc_shell` (`tool_data/fc/`) |
| Equivalência RTL × netlist | Formality (`tool_data/fm/`) |
| DRC e LVS oficiais | IC Validator (chamado de dentro do Fusion Compiler) |
| Sign-off de timing e parasitas | PrimeTime e StarRC (previstos; ainda não estão no fluxo) |

O `lm_shell` cria a NDM; o `fc_shell` não reconhece os comandos do Library
Manager (aviso CMD-005).

---

## ADR-002: Configuração do processador

- **Status:** vigente
- **Fonte primária:** manifesto e manual do usuário do CV32E40P (OpenHW)
- **Nível:** júnior
- **Decidido por:** Alanna Santos, Apolonio Neto
- **Rascunhado com:** Claude Code

| Item | Decisão |
|---|---|
| RTL | `third_party/cv32e40p`, submódulo fixado na tag `cv32e40p_v1.8.3`, só leitura |
| Topo | `cv32e40p_top`, bloco sem pads; os pinos ficam na borda do bloco |
| Parâmetros | `COREV_PULP=0, COREV_CLUSTER=0, FPU=0, ZFINX=0, NUM_MHPMCOUNTERS=1` (RV32IMC) |
| Banco de registradores | com flip-flops (`cv32e40p_register_file_ff.sv`) |
| Clock gating do RTL | `rtl/cv32e40p_clock_gate_saed32.sv`: o wrapper `cv32e40p_clock_gate` usa a célula `CGLPPRX2_<família>` da biblioteca, protegida com `dont_touch` |
| Teste (DFT) | nenhum; `scan_cg_en_i` fixo em 0 no SDC |
| Reset | `rst_ni` assíncrono; o sincronizador fica com quem integrar o bloco |

---

## ADR-003: Família de células

- **Status:** vigente
- **Fonte primária:** requisito do projeto
- **Nível:** requisito

O fluxo completo é feito primeiro com a família **HVT** (transistor de tensão
de limiar alta: mais lento e com menos vazamento). LVT e RVT vêm depois, com o
mesmo SDC e o mesmo período, para comparar as três famílias.

---

## ADR-004: Clock de 8 ns (125 MHz)

- **Status:** vigente
- **Fonte primária:** requisito do projeto
- **Nível:** requisito

`CLK_PERIOD = 8.0` em `tool_data/fc/00_tech_setup.tcl`. O SDC não tem valor
padrão: sem o `00_tech_setup.tcl`, ele para com erro. Pela documentação da
biblioteca (frequência de referência da Tabela 1.4), 8 ns é um clock folgado.

---

## ADR-005: Netlist flat

- **Status:** vigente
- **Fonte primária:** requisito do projeto (flat permitido)
- **Nível:** júnior

`compile.flow.autoungroup true` (`01_init_design.tcl`, bloco 1.6). Resultado
esperado: "Hierarchical Cell Count: 1" no `report_qor`. Esse 1 é o `core_i`
(cv32e40p_core): a netlist é flat abaixo do core, e o arquivo `.v` tem 2
módulos. Nos relatórios, dizer "flat abaixo do core_i".

---

## ADR-006: Corners

- **Status:** proposta (vale nos scripts; fica vigente quando a dupla concluir o estudo E01)
- **Fonte primária:** databook da biblioteca
  (SAED32.28nm Digital Standard Cell Library, rev. 01/2012, na pasta `doc` do PDK):
  Tabela 1.6 (p. 19), corners agrupados em conjuntos de tensão; §1.3 (p. 18),
  biblioteca especificada para 1,05 V. Atributos `nom_*` de cada `.lib`.
- **Estudo:** `docs/estudos/E01-corners.md`
- **Nível:** júnior
- **Decidido por:** Alanna Santos, Apolonio Neto
- **Rascunhado com:** Claude Code

| Corner | Arquivo | Processo / tensão / temperatura | Fio (TLU+) |
|---|---|---|---|
| ss (lento) | `saed32<vt>_ss0p95v125c.db` | 0,99 / 0,95 V / 125 °C | Cmax |
| tt (típico) | `saed32<vt>_tt1p05v25c.db` | 1,00 / 1,05 V / 25 °C | nominal |
| ff (rápido) | `saed32<vt>_ff1p16vn40c.db` | 1,01 / 1,16 V / −40 °C | Cmin |
| checagem | `saed32<vt>_ss0p95vn40c.db` | 0,99 / 0,95 V / −40 °C | Cmax |

- Os três corners são do mesmo conjunto da Tabela 1.6 (o de 1,05 V). Não se
  misturam corners de conjuntos diferentes: o `ss0p75v125c`, por exemplo, é do
  conjunto "middle voltage".
- A faixa de tensão da Tabela 1.4 não bate com o ff de
  1,16 V da Tabela 1.6; por isso o argumento é a Tabela 1.6.
- **Setup e hold são analisados e relatados nos três corners** (requisito).
  Potência: otimizada no tt e relatada nos três corners
  (`03_power_ss.rpt`, `03_power_tt.rpt`, `03_power_ff.rpt`).
- O corner de checagem serve para medir a inversão de temperatura (E01,
  passo 7).

---

## ADR-007: SDC

- **Status:** em estudo (atrasos de E/S: E04; margens: E08). Orientação do professor em 23/11: refazer os atrasos de E/S de acordo com o PDK da SAED32 (R17); até lá, os valores abaixo continuam nos scripts
- **Fonte primária:** SDC de exemplo do upstream
  (`third_party/cv32e40p/constraints/cv32e40p_core.sdc`, Solderpad 2.0)
- **Estudo:** `docs/estudos/E04-orcamento-es.md`, `docs/estudos/E08-margens.md`
- **Nível:** avançada (mudar exige pergunta ao professor)
- **Decidido por:** Alanna Santos, Apolonio Neto
- **Rascunhado com:** Claude Code

| Item | Valor hoje |
|---|---|
| Base | derivado do SDC do upstream, mantendo a atribuição |
| Atrasos de E/S | como fração do período: entradas OBI 20 %, saídas OBI 20 %, IRQ 20 % entrada / 25 % saída, entradas quase estáticas e demais entradas 10 %, demais saídas 20 %, `core_sleep_o` 25 %. Decisão da dupla em 2026-12-02 (ver a tabela abaixo) |
| Entradas quase estáticas | atraso de 10 %, sem `false_path` (continuam checadas) |
| Incerteza do clock | antes do CTS: setup 0,30 ns, hold 0,10 ns; depois do CTS: 0,15 / 0,05 ns (`07_cts.tcl`) |
| Ambiente | transição de entrada 0,10 ns; carga de saída `set_load 1` = 1 fF (unidade da biblioteca: `report_units`, rodada `pnr_hvt_20261209-110607`); transição do clock ideal 0,10 ns. **Não vêm do SDC do upstream** (que não tem incerteza, transições nem carga): entraram no primeiro commit (`f6d6c74`) sem fonte |
| Limites de transição e capacitância | os da biblioteca |
| Modo | `set_case_analysis 0` em `scan_cg_en_i` |

O SDC é lido com `source` em **cada** cenário (os atrasos de E/S valem por
cenário). Avisos TIM-010 em bits que o RTL não usa (por exemplo
`boot_addr_i[1:0]`, bits de `irq_i` fora do `IRQ_MASK`) são esperados.

### Mudança de 2026-12-02: atrasos de E/S

Decisão nossa (Alanna Santos e Apolonio Neto), em resposta ao R17.

| Arquivo | Parâmetro | Antes (Git) | Agora (T = 8 ns) | Impacto esperado |
|---|---|---|---|---|
| `constraints/cv32e40p_baseline.sdc` | `in_delay_irq` | 0,50 × T (4,0 ns) | 0,20 × T (1,6 ns) | setup das entradas de IRQ alivia; hold dessas entradas um pouco mais justo |
| `constraints/cv32e40p_baseline.sdc` | `in_delay_obi` | 0,80 × T (6,4 ns) | 0,20 × T (1,6 ns) | maior folga de setup nas entradas OBI; menos upsizing, tende a menos área e potência |
| `constraints/cv32e40p_baseline.sdc` | `out_delay_obi` | 0,60 × T (4,8 ns) | 0,20 × T (1,6 ns) | setup das saídas OBI alivia; hold das saídas mais exigente |
| `constraints/cv32e40p_baseline.sdc` | `out_delay_other` | 0,60 × T (4,8 ns) | 0,20 × T (1,6 ns) | idem, nas demais saídas |

- **Motivo:** valores escolhidos a dedo pela dupla (escolha própria), sem
  estudo nem fonte primária por enquanto; o E04 ainda não foi concluído
- **Decidido por:** Alanna Santos, Apolonio Neto
- **Rascunhado com:** Claude Code

### Mudança de 2026-12-10: carga de saída

Decisão nossa (Alanna Santos e Apolonio Neto), seguindo a sugestão do
professor sobre a carga de saída (R18).

| Arquivo | Parâmetro | Antes (Git) | Agora | Impacto esperado |
|---|---|---|---|---|
| `constraints/cv32e40p_baseline.sdc` | `OUT_LOAD` (`set_load` em todas as saídas) | 5 fF | 1 fF | a célula que dirige cada saída enxerga menos carga: menos atraso nos caminhos que terminam em saída (o pior setup ss da rodada `pnr_hvt_20261209-110607` termina em `instr_addr_o[4]`, −0,021745 ns) e menos violações de capacitância nessas redes |

- **Motivo:** o 5 não tinha fonte (não vem do upstream) e o professor o
  achou alto demais (R18)
- **Mantido:** nenhum `set_max_capacitance`; continuam os limites da
  biblioteca. Um limite mais apertado aumentaria as violações elétricas
  enquanto a síntese parar no `logic_opto` (E03). A ideia de usá-lo veio de
  uma colega de outra dupla (outro clock e outras constraints), não do
  professor: candidato a experimento no E03 se o resíduo do 06 não zerar no
  07/08
- **Unidade:** fF. `report_units` na rodada `pnr_hvt_20261209-110607`
  (2026-12-10): "capacitance : 1.00fF", definida pela biblioteca
- **Antes:** no pior caminho de setup ss dessa rodada, a última célula antes
  de `instr_addr_o[4]` é uma `OA22X1_HVT` (atraso de 0,44 ns, chegada de
  6,12 ns, exigido 6,10 ns). É ela que enxerga a carga de saída
- **A conferir:** o efeito, comparando a rodada nova com a
  `pnr_hvt_20261209-110607`
- **Decidido por:** Alanna Santos, Apolonio Neto
- **Rascunhado com:** Claude Code

---

## ADR-008: Variação no chip (OCV)

- **Status:** em estudo (E08)
- **Estudo:** `docs/estudos/E08-margens.md`
- **Nível:** avançada

Derate de ±5 % em clock e dados, nos três corners (`02_scenarios.tcl`, bloco
2.4). O E08 mede quanto pesa e leva a pergunta ao professor.

---

## ADR-009: Clock gating

- **Status:** vigente nos scripts (a dupla confere no estudo E06)
- **Fonte primária:** `man set_clock_gating_objects`: a inserção automática é
  o padrão ("-include ... is the default for all objects in the design");
  `-exclude <hierarquia>` tira todos os registradores dela; o comando tem que
  vir antes do `compile_fusion`.
- **Estudo:** `docs/estudos/E06-clock-gating.md`
- **Nível:** júnior para cumprir; avançada para mudar

Só o clock gating do RTL. O `03_synth.tcl`, bloco 3.0b, roda
`set_clock_gating_objects -exclude [get_cells core_i]` e grava
`rpt/03_clock_gating.rpt`. Resultado esperado: um único clock gate na
netlist, o do RTL (`sleep_unit_i/core_clock_gate_i/u_icg`, célula
`CGLPPRX2_HVT`).

---

## ADR-010: Células proibidas e liberadas

- **Status:** vigente (proibição); TIEH/TIEL liberadas no `03_synth.tcl` (bloco 3.0), à espera da confirmação do professor
- **Fonte primária:** requisito do projeto (proibir uma célula com `dont_use`
  vale para todo o design e exige estudo sólido)
- **Estudo:** `docs/estudos/E05-or2x1.md`
- **Nível:** avançada

- Nenhuma célula é proibida pela dupla. Problema de DRC concentrado numa
  célula é tratado localmente, no roteamento, depois de estudo e de pergunta
  ao professor.
- O `03_synth.tcl` libera as células de tie (TIEH/TIEL), que a biblioteca
  marca `dont_touch`: sem elas, saídas constantes ficam ligadas direto no
  VSS/VDD e aparecem como terminais soltos no `check_pg_connectivity`. Mexer
  em atributo de célula da biblioteca é decisão avançada: levar ao professor.

---

## ADR-011: Floorplan

- **Status:** proposta (conferir com a área da síntese, critério 04.2)
- **Nível:** júnior

| Item | Valor | Motivo |
|---|---|---|
| Ocupação do core | 70 % | deixa espaço para buffers do CTS, correção de hold e fios |
| Formato | quadrado (`-side_ratio {1 1}`) | bloco sem macros; encurta os fios mais longos |
| Margem core → borda | 5 µm | espaço para o anel de alimentação (`05_pg.tcl`) |
| Pinos | `place_pins -self` | distribuição automática pelas bordas |

---

## ADR-012: Organização das pastas

- **Status:** vigente
- **Nível:** júnior

Um diretório por ferramenta em `tool_data/` (`vcs`, `lint`, `fc`, `fm`), com os
scripts do fluxo numerados de `00` a `09` e rodados bloco a bloco. `scripts/`
guarda os ajudantes. As saídas ficam em `runs/<etapa>_<família>_<data>/`, uma
pasta por rodada, fora do Git. A NDM fica em `ndm_lib/`, fora do Git.

---

## ADR-013: Idioma

- **Status:** vigente
- **Nível:** júnior

Documentação, comentários e mensagens de commit em português do Brasil. Em
inglês: nomes de arquivos, identificadores, comandos, opções e nomes de
métricas. Termo técnico em inglês é explicado na primeira vez em que aparece.

---

## ADR-014: Python no servidor só com a biblioteca padrão

- **Status:** vigente
- **Nível:** júnior

Os coletores que rodam no servidor (`scripts/analysis/coleta_metricas.py`) usam
só a biblioteca padrão, compatíveis com Python 3.6 ou mais novo. Tabelas e
gráficos (pandas) rodam no Windows (`requirements-analysis.txt`).

---

## ADR-015: O que entra no Git

- **Status:** vigente
- **Fonte primária:** requisito do projeto (no GitHub só scripts, relatórios e
  logs; nunca arquivos do PDK)
- **Nível:** requisito

- Entram: scripts, documentos, SDC, o wrapper de RTL e, se a dupla decidir,
  relatórios (`.rpt`) e logs de rodadas oficiais, conferidos antes.
- Nunca entram: arquivos do PDK ou derivados (`.db .lib .ndm .tf .lef .gds
  .tluplus .spef .sdf`, runsets), saídas binárias das ferramentas, NDM, nem
  material confidencial do curso. O hook `.githooks/pre-commit` barra as
  extensões proibidas e arquivos acima de 5 MB (ative com
  `git config core.hooksPath .githooks`).
- Commits com o e-mail "noreply" do GitHub.

---

## ADR-016: PDK lida por links simbólicos dentro do projeto

- **Status:** vigente (2026-12-03)
- **Fonte primária:** orientação do professor sobre a organização das pastas
  (data: [preencher])
- **Nível:** júnior
- **Decidido por:** Alanna Santos, Apolonio Neto
- **Rascunhado com:** Claude Code

Os scripts não apontam mais para a pasta da PDK no servidor. Cada arquivo da
PDK que o fluxo usa tem um link simbólico numa pasta do projeto, por tipo, e os
scripts leem desse link:

| Pasta | Links (só a família HVT) | Quem usa |
|---|---|---|
| `tech/` | `.tf`, os três `.tluplus` (Cmax, nominal, Cmin), o `.map`, o runset `.rs` do DRC e o `.gds` das células | `00_tech_setup.tcl`, `08_route.tcl`, `09_finish.tcl`, `create_ndm.tcl` |
| `db/` | os quatro `.db` da HVT (ss 125 °C, tt, ff, ss −40 °C) | `create_ndm.tcl`, `fm.tcl` |
| `lef/` | o `.lef` das células HVT | `create_ndm.tcl` |

- Nada é copiado: o link só aponta para o arquivo da PDK.
- Os links são criados em cada clone pelo `local/setup_pdk_links.sh`, com a
  lista `local/lista_pdk.txt`. Os dois ficam fora do Git (`local/` no
  `.gitignore`) e são passados entre a dupla por fora. As extensões dos links
  já estão no `.gitignore`, então eles nunca sobem.
- Sem os links, os scripts param com "arquivo não encontrado".
- A NDM continua gerada em `ndm_lib/` pelo `create_ndm.tcl` (não é link).

---

## ADR-017: A `main` só recebe o que a Alanna revisou

- **Status:** vigente (2026-12-10)
- **Fonte primária:** decisão de organização da dupla (não é decisão técnica
  do chip)
- **Nível:** organização do repositório
- **Decidido por:** Alanna Santos (dona do repositório); Apolonio Neto
  concordou em 2026-12-10 (recado à Alanna)
- **Rascunhado com:** Claude Code

Motivo: em dezembro, mudanças de SDC e de scripts chegaram à `main` sem a
outra pessoa revisar (por exemplo, os atrasos de E/S a 20 % sem estudo), e
rodadas foram feitas com versões diferentes do fluxo. Com revisão antes do
merge, cada número tem uma versão conhecida e conferida.

Como funciona:

1. O Apolonio começa sempre da `main` atualizada e cria uma branch:
   ```bash
   git switch main
   git pull
   git switch -c apolonio/<assunto>      # exemplo: apolonio/floorplan-04
   ```
2. Faz os commits nessa branch e envia:
   ```bash
   git push -u origin apolonio/<assunto>
   gh pr create --base main --fill       # ou pelo site do GitHub
   ```
   O PR usa o modelo `.github/pull_request_template.md` (rodada, hash,
   quem rodou, checklist).
3. A Alanna lê o PR (`gh pr diff <número>`), pede correções se precisar e, se
   estiver correto, faz o merge (`gh pr merge <número> --merge`). Só então a
   mudança entra na `main`.
4. Depois do merge, os dois fazem `git switch main && git pull`.

Proteção:

- `.githooks/pre-commit` recusa commit na `main` de quem não é a Alanna
  (`git config user.name`), e `.githooks/pre-push` recusa push para a `main`.
  Os dois valem nos clones com `git config core.hooksPath .githooks`.
- Os hooks rodam só no computador de cada um. A proteção de verdade é a regra
  de proteção da `main` no GitHub (exigir PR com aprovação), configurada pela
  dona do repositório (`TODO(verify)`: ativada ou não).
- Agentes de IA seguem a regra 11 do `AGENTS.md`.

---

## ADR-018: Decisões técnicas avançadas são da dupla

- **Status:** vigente (2026-12-10)
- **Fonte primária:** orientação do professor (R20): ele não define os
  detalhes técnicos; a dupla adapta a partir do projeto base
- **Nível:** organização do projeto (muda a regra 6 do `AGENTS.md`)
- **Decidido por:** Alanna Santos. Apolonio Neto: `TODO(verify)`: confirmar
- **Rascunhado com:** Claude Code

Antes, decisão avançada (atrasos de E/S, margens, regras de clock, estratégia
da ferramenta) esperava a resposta do professor. Agora:

1. O ponto de partida é o projeto base (SDC e exemplos do upstream
   `third_party/cv32e40p`, scripts atuais) e a documentação da ferramenta e
   da biblioteca.
2. Cada mudança é **uma por vez**, medida numa rodada identificada, com o
   antes e o depois anotados no estudo correspondente.
3. A dupla decide num ADR (status, motivo, rodada que mostra o efeito).
4. O professor é consultado sobre requisitos e quando a dupla não souber
   explicar um resultado.

"Ir rodando até dar certo" vale com essas três condições: uma variável por
vez, número de uma rodada, e os dois sabendo explicar. Mudança que só faz o
número passar, sem explicação, não entra.

---

## ADR-019: CTS com o padrão da ferramenta

- **Status:** proposta (2026-12-10), aguardando os dois autores
- **Fonte primária:** rodada `pnr_hvt_20261210-130417`, `rpt/07_clock_qor.rpt`
  e `report_qor -summary` depois do 07; o projeto base não tem restrições de
  CTS (E09)
- **Estudo:** `docs/estudos/E09-cts.md`
- **Nível:** avançada (ADR-018)
- **Decidido por:** `TODO(verify)`: Alanna Santos e Apolonio Neto
- **Rascunhado com:** Claude Code

O `07_cts.tcl` continua sem alvo de skew, sem transição máxima no clock e sem
regra de roteamento própria para o clock. Motivo: sem restrições, a árvore
saiu com skew global de 0.19 ns no ss, nenhuma violação no clock, e setup e
hold passando nos três corners. Restringir sem um problema medido seria
mudar por mudar.

Reavaliar se, no 08, aparecer violação de timing ligada ao clock ou DRC nos
fios do clock (candidato: regra de roteamento do clock, avisos CTS-038 e
OPT-902).

