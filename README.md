# CV32E40P - RTL ao GDSII utilizando SAED32

Implementação física do processador RISC-V **CV32E40P** (OpenHW Group, RV32IMC)
como bloco sem pads, com o **Synopsys Fusion Compiler** e a biblioteca
educacional **SAED32** (32 nm), família HVT, a **8 ns (125 MHz)**, analisada em
três corners.

Projeto de [Alanna Santos](https://github.com/alannasant0s) e
[Apolonio Neto](https://github.com/apolonioneto) na residência **CI Expert**, polo UFCG,
trilha de Physical Design (2026).

> *English summary:* RTL-to-GDSII implementation of the OpenHW CV32E40P RISC-V
> core (RV32IMC) as a padless hard block, using Synopsys Fusion Compiler and the
> SAED32 32 nm educational library (HVT cells), at 8 ns (125 MHz), analysed in
> three PVT corners. Work in progress: RTL simulation and lint passed; logic
> synthesis now meets setup in all three corners (Formality equivalent),
> pending the authors' joint review and advisor confirmation of the I/O
> constraints; physical stages next. Each design decision is tied to a primary source and a written study
> (studies in progress), and every stage has numeric acceptance criteria. Documentation
> is in Brazilian Portuguese.

![Diagrama de blocos do CV32E40P](docs/img/cv32e40p_diagrama_blocos.png)

*Diagrama de blocos do CV32E40P. Fonte: OpenHW Group, documentação do
cv32e40p (Solderpad Hardware License).*

## Situação

| Etapa | Situação |
|---|---|
| Simulação do RTL (VCS) e lint | **simulação passou (18/11/2026)**: "Hello World" e `EXIT SUCCESS` ([registro](docs/sim-vcs.md)); **lint passou (18/11/2026)**: 0 latches, todos os avisos justificados ([registro](docs/lint.md)) |
| Biblioteca (NDM) e corners | **feita (17/11/2026)**: NDM da HVT com 0 erros, quatro corners ([registro](docs/rodadas/pnr_hvt_20261117-170523.md)); corners pelo databook da biblioteca (estudo E01, a concluir) |
| **Síntese lógica** (scripts `01` a `03`) e Formality | **passa nos critérios da etapa 03 (rodada de 10/12/2026)**: setup fecha nos três corners, Formality equivalente; falta a revisão da dupla e confirmar com o professor as premissas de E/S do SDC ([registro](docs/rodadas/pnr_hvt_20261210-130417.md)). Histórico: **primeira rodada (17/11/2026), não aceita.** Setup de entradas e saídas no ss e no tt fora do critério (estudo E04); violações elétricas relatadas e explicadas, com zero exigido no placement (estudo E03). Na reunião de 23/11/2026, o professor orientou refazer os atrasos de entrada e saída do SDC de acordo com o PDK da SAED32 (estudo E04); em 02/12/2026 a dupla passou esses atrasos para 20 % do período (ADR-007). **Segunda rodada (09/12/2026):** setup ss −0,022 ns (1 caminho, até `instr_addr_o[4]`), tt e ff com folga; Formality equivalente. Em 10/12/2026 a carga de saída do SDC baixou de 5 para 1 fF, por sugestão do professor (ADR-007, R18); rodada nova a fazer. Entrega prevista para o fim de novembro de 2026 |
| Floorplan, alimentação, placement, árvore de clock, roteamento, acabamento (`04` a `09`) | scripts prontos; rodam depois da síntese aceita, com os estudos E09 e E10 antes |

### Síntese lógica atual (10/12/2026, HVT, 8 ns)

Folgas em ns; entre parênteses, o número de caminhos violados. SDC com
atrasos de E/S a 20 % do período e carga de saída de 1 fF (ADR-007).

| Corner | Setup | Hold |
|---|---|---|
| ss 0,95 V 125 °C | +0,149 | +0,231 |
| tt 1,05 V 25 °C | +2,009 | +0,099 |
| ff 1,16 V −40 °C | +3,804 | −0,003 (1) |

Área de 47.741 µm², 12.626 células, potência estimada de 51,1 mW no tt.
Formality: 2243 pontos, 0 falhas. Hold do ff dentro do limite do projeto
(−0,01 ns), corrigido no CTS. 1351 redes com violação elétrica, corrigidas
pela ferramenta no placement (estudo E03). Registro completo:
[docs/rodadas/pnr_hvt_20261210-130417.md](docs/rodadas/pnr_hvt_20261210-130417.md).
Primeira rodada (17/11, setup ss −1,287 ns):
[docs/rodadas/pnr_hvt_20261117-170523.md](docs/rodadas/pnr_hvt_20261117-170523.md).

Os resultados finais de cada etapa entram aqui quando ela passar nos
critérios de aceite.
O detalhe do que está em andamento fica em [docs/estado-atual.md](docs/estado-atual.md).

## Como o projeto é feito

O projeto é também um exercício de método, para uma dupla que está aprendendo
projeto físico:

- **Requisitos do projeto acima de tudo** ([requisitos](docs/requisitos-professor.md)).
- **Nada é "confirmado" sem fonte primária**: databook com página e tabela,
  `man` da ferramenta ou requisito ([método](docs/metodo-de-trabalho.md)).
- **Cada decisão tem um estudo**, com o experimento feito pela dupla, uma
  variável por vez ([estudos E01 a E10](docs/estudos/README.md)), e um registro
  ([decisões](docs/decisions.md)).
- **Decisões avançadas** (proibir células, mudar o orçamento de E/S, margens,
  restrições de roteamento) só depois de perguntar ao professor, levando o estudo.
- **Cada etapa tem critério de aceite numérico**, nos três corners
  ([critérios](docs/criterios-aceite.md)). Exemplo: violação de timing aceita
  só se for menor que 0,01 ns.
- **Conferir o que a ferramenta faz sozinha.** Numa síntese de validação, antes desta
  decisão, o Fusion Compiler inseria clock gates que não estavam no RTL,
  porque a inserção automática vem ligada por padrão. Desligamos (`set_clock_gating_objects`),
  e a netlist ficou só com o clock gate que o próprio RTL já tem
  ([ADR-009](docs/decisions.md), [estudo E06](docs/estudos/E06-clock-gating.md)).

## Configuração

| Item | Valor |
|---|---|
| RTL | `third_party/cv32e40p`, tag `cv32e40p_v1.8.3` (submódulo, sem alterações) |
| Parâmetros | sem PULP, sem FPU, `NUM_MHPMCOUNTERS=1` |
| Clock | 8 ns (125 MHz) |
| Netlist | flat abaixo do `core_i` |
| Corners | ss 0,95 V 125 °C (Cmax) · tt 1,05 V 25 °C (nominal) · ff 1,16 V −40 °C (Cmin); setup e hold nos três |
| Restrições | SDC derivado do exemplo do upstream (`constraints/cv32e40p_baseline.sdc`) |
| Ferramentas | VCS, VC SpyGlass, Library Manager, Fusion Compiler, Formality; IC Validator nas etapas físicas |

## Fluxo

| Script | Etapa |
|---|---|
| `tool_data/vcs/` | simulação do RTL ([guia](docs/sim-vcs.md)) |
| `tool_data/lint/lint.tcl` | lint ([guia](docs/lint.md)) |
| `tool_data/fc/create_ndm.tcl` | biblioteca da SAED32 no formato do Fusion Compiler (NDM) |
| `tool_data/fc/00_tech_setup.tcl` | variáveis do projeto e da tecnologia |
| `tool_data/fc/01_init_design.tcl` | leitura do RTL e netlist flat |
| `tool_data/fc/02_scenarios.tcl` | corners, cenários e SDC |
| `tool_data/fc/03_synth.tcl` | síntese lógica e relatórios nos três corners |
| `tool_data/fm/fm.tcl` | equivalência RTL × netlist (Formality) |
| `tool_data/fc/04_floorplan.tcl` a `09_finish.tcl` | floorplan, rede de alimentação, placement, árvore de clock, roteamento com DRC oficial, acabamento e GDS |

Cada script é rodado **bloco a bloco** no `fc_shell` (marcas `### BLOCO x.y`),
com o que conferir em cada bloco nas linhas `# CONFERIR`. As explicações de cada
bloco estão em [docs/passo-a-passo-sintese.md](docs/passo-a-passo-sintese.md).

## Como rodar

Num servidor com as ferramentas Synopsys e a SAED32 instaladas:

```bash
git clone --recurse-submodules https://github.com/alannasant0s/cv32e40p-asic-flow.git
cd cv32e40p-asic-flow
git config core.hooksPath .githooks          # hooks: barram arquivos do PDK e commit/push na main sem revisão (ADR-017)
source /Tools/synopsys-scripts/snps.sh       # carrega as ferramentas (ajuste ao seu servidor)
local/setup_pdk_links.sh local/lista_pdk.txt # links da PDK em tech/, db/ e lef/ (rode antes com DRY=1)
scripts/gen_filelist.sh --synthesis          # lista de arquivos do RTL
lm_shell -x "set VT hvt" -file tool_data/fc/create_ndm.tcl -batch
fc_shell                                      # e então os blocos do 01 ao 03
```

O plano está em [docs/plano-de-trabalho.md](docs/plano-de-trabalho.md) e o passo a passo da síntese, comando por comando, em [docs/passo-a-passo-sintese.md](docs/passo-a-passo-sintese.md).
Os scripts leem a PDK por **links simbólicos** em `tech/`, `db/` e `lef/`, na
raiz do clone (ADR-016 em [docs/decisions.md](docs/decisions.md)). O script que
cria os links (`local/setup_pdk_links.sh`) e a lista dos arquivos
(`local/lista_pdk.txt`) ficam fora do Git e são passados entre a dupla por fora.
Sem os links, os scripts param com "arquivo não encontrado".

## Organização

```
constraints/   SDC
rtl/           wrapper de clock gating para a SAED32
tool_data/     scripts por ferramenta (vcs, lint, fc, fm)
scripts/       ajudantes (filelist, coleta de métricas, PDF)
docs/          requisitos, plano, método, critérios, decisões, estudos, guias
tech/ db/ lef/ links simbólicos para os arquivos da PDK (fora do Git)
local/         script e lista dos links (fora do Git)
third_party/   RTL do CV32E40P (OpenHW, submódulo)
```

## Uso de IA

O projeto usa assistentes de IA para escrever e revisar textos e scripts. A
dupla roda as ferramentas, confere os resultados e toma as decisões. Detalhes
em [docs/ai-usage.md](docs/ai-usage.md).

## Licença

Os arquivos dos autores são distribuídos sob a **Apache License 2.0**
([LICENSE](LICENSE)). O RTL do CV32E40P, o SDC derivado do exemplo do upstream e
as figuras em `docs/img/` seguem a **Solderpad Hardware License** ([NOTICE](NOTICE)). A biblioteca SAED32 e
as ferramentas Synopsys não fazem parte deste repositório.
