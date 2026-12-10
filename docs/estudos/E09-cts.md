# E09 — Restrições da árvore de clock (CTS)

**Pergunta:** que restrições a árvore de clock precisa ter antes de rodar o `07_cts.tcl`?
**Nível:** avançada (decisão da dupla com estudo e rodada, ADR-018)
**Situação:** aberto. **Fazer antes do 07.**

## Por que este estudo existe

O `07_cts.tcl` roda o `clock_opt` **sem nenhuma restrição** de árvore:

- não há alvo de skew;
- não há limite de transição no clock. A biblioteca HVT não tem um limite
  padrão de transição; cada pino tem o seu (da ordem de 1 ns), o que é largo
  demais para um clock;
- não há regra de fio própria para o clock (NDR: fio mais largo ou com mais
  espaço, que deixa o clock menos sensível a ruído);
- não há lista de células permitidas na árvore (só buffers e inversores de
  clock);
- o clock gate do RTL está `dont_touch`, então o CTS não pode trocar o tamanho
  dele, mesmo alimentando boa parte do processador.

Sem essas restrições, a ferramenta pode construir uma árvore com skew alto
demais para um clock de 8 ns, e o hold e o setup pioram depois do CTS. Este
estudo define, com fonte, as restrições e os valores a propor ao professor.

## Projeto base (conferido em 2026-12-10)

O upstream (`third_party/cv32e40p`) não tem nada de fluxo físico: o único
arquivo de constraints é o SDC de exemplo da síntese (período e atrasos de
E/S). Não há alvo de skew, latência, transição de clock, regra de roteamento
nem incerteza. O ponto de partida do CTS é, então, o padrão da ferramenta
(`clock_opt` sem restrições, como o `07_cts.tcl` faz hoje): rodar, medir
(passo 2) e só então decidir o que restringir.

## O que precisamos saber

- **Skew:** diferença de chegada do clock entre flip-flops. **Global** é entre
  o mais cedo e o mais tarde do chip inteiro; **local** é entre flip-flops que
  conversam entre si. O que importa para o timing é o local. O
  `report_clock_qor` mostra qual? (ler o `man`).
- **Latência:** quanto o clock demora do pino até os flip-flops. Afeta os
  caminhos de entrada e saída (estudo E04).
- **Transição do clock:** borda lenta piora o setup/hold dos flip-flops e o
  consumo.

## Fonte primária

- `man clock_opt`, `man report_clock_qor` e a documentação de CTS do Fusion
  Compiler: nomes dos comandos de alvo de skew, transição máxima no clock,
  NDR e células de CTS (`TODO(verify)` para cada nome antes de usar).
- O requisito do professor.

## Experimento (rodado por nós)

1. Ler no `man` como se definem: alvo de skew, transição máxima no clock,
   células da árvore e NDR. Anotar os nomes exatos.
2. Rodar o 07 como está (numa cópia do bloco) e anotar: skew global e local,
   latência, transição máxima no clock, número e tipos de buffers, área.
3. Propor ao professor valores para cada restrição, com o resultado do passo 2
   e a justificativa.
4. Depois da resposta: aplicar no 07 e rodar de novo; comparar.

## Resultado anotado

| Rodada | Quem rodou | Skew global / local | Latência | Transição máx. no clock | Buffers | Observação |
|---|---|---|---|---|---|---|
| `pnr_hvt_20261210-130417` (sem restrições) | Alanna | global ss 0.19 / tt 0.08 / ff 0.07 ns; local não reportado no resumo | máx. ss 0.50 / tt 0.28 / ff 0.15 ns | 0 violações no clock | 53 repetidores, 4 níveis, 260.24 µm² | setup e hold passam nos três corners (07.1); 10516.92 µm de fio de clock |

## Conclusão

(Rascunho, rodada de 10/12.) Sem nenhuma restrição, o `clock_opt` montou
uma árvore de 4 níveis e 53 repetidores para os 2129 flip-flops, sem
violação de transição ou capacitância no clock. O pior skew global é
0.19 ns no ss (2,4 % do período de 8 ns) e a maior latência 0.50 ns. Com a
árvore real, setup e hold passam nos três corners, e o hold do ff, que era
−0.0036 antes do CTS, ficou em +0.016. Não há sinal de que uma restrição
de skew ou de transição seja necessária. O que continua sem tratamento é a
regra de roteamento do clock (avisos CTS-038 e OPT-902): só o roteamento
(08) mostra se o clock sem regra própria causa problema.

Falta: o skew local (`report_clock_qor` com outro `-type`;
`TODO(verify)` no `man report_clock_qor`).

## Decisão

Proposta ADR-019 (`docs/decisions.md`): manter o CTS sem restrições extras
e reavaliar depois do 08.
