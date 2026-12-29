# CV32E40P: do RTL ao GDSII na SAED32 (em andamento)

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
> three PVT corners. Work in progress: RTL simulation, lint, logic synthesis
> (Formality equivalent), floorplan, power grid, placement and a baseline clock
> tree have been run; setup and hold are met in all three corners after CTS.
> Routing is next. Documentation is in Brazilian Portuguese.

![Diagrama de blocos do CV32E40P](docs/img/cv32e40p_diagrama_blocos.png)

*Diagrama de blocos do CV32E40P. Fonte: OpenHW Group, documentação do
cv32e40p (Solderpad Hardware License).*

## Situação

Rodada atual: `pnr_hvt_20261210-130417`, de 10/12/2026 ([registro completo](docs/rodadas/pnr_hvt_20261210-130417.md)).

| Etapa | Situação |
|---|---|
| Simulação do RTL e lint | Feitos: `EXIT SUCCESS` na [simulação](docs/sim-vcs.md) e 0 latches no [lint](docs/lint.md) |
| Síntese lógica | Setup atendido nos três corners; Formality com 2243 pontos e 0 falhas. Falta a revisão da dupla |
| Floorplan | Feito: utilização de 70 % e 379 pinos posicionados |
| Rede de alimentação | Feita: sem fios soltos e sem erros de DRC. Os pinos de alimentação do bloco ainda estão em estudo |
| Placement | Feito: 0 violações de legalidade; 7 redes com excesso de capacitância |
| Árvore de clock | Linha de base feita: setup e hold atendidos nos três corners; resta 1 rede com excesso de capacitância (16,10 fF, limite de 16 fF) |
| Roteamento | Próxima etapa |
| Acabamento e GDSII | A fazer |

### Resultados depois da árvore de clock

Folgas em ns, com clock de 8 ns, atrasos de E/S a 20 % do período e carga de
saída de 1 fF. As redes de dados ainda não foram roteadas, então os valores
podem mudar na próxima etapa.

| Corner | Setup | Hold |
|---|---|---|
| ss 0,95 V 125 °C | +0,493 | +0,193 |
| tt 1,05 V 25 °C | +2,487 | +0,094 |
| ff 1,16 V −40 °C | +3,976 | +0,016 |

Área de 50.616 µm² e 13.611 células. A árvore de clock atende 2129 registradores
e outros pontos de clock, com skew global de até 0,19 ns.

As premissas de entrada e saída do SDC ainda estão em estudo
([E04](docs/estudos/E04-orcamento-es.md)).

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
