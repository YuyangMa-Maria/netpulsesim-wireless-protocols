# NetPulseSim

MATLAB simulations for energy-aware wireless sensor network protocols.

NetPulseSim compares classical MAC and routing behavior in low-power sensor networks. The project studies how node density, backoff, collision behavior, duty cycling, and chain-based routing affect energy consumption and successful transmission rates.

## Project Highlights

- CSMA/CA simulator with contention windows, retransmission limits, ACK timing, and energy accounting.
- S-MAC simulator with listen/sleep duty cycling for reduced idle-listening energy.
- Joint protocol comparison script that sweeps node counts and records collisions, backoff, successful sends, and total energy.
- PEGASIS baseline and improved PEGASIS variant for chain-based routing in wireless sensor networks.
- Clean MATLAB project structure suitable for quick inspection and reproduction.

## Repository Structure

```text
.
|-- src/
|   |-- csma_ca_simulation.m
|   |-- smac_simulation.m
|   |-- protocol_comparison.m
|   |-- pegasis_original.m
|   `-- pegasis_improved.m
`-- README.md
```

## What It Models

The MAC-layer simulations vary network size from 5 to 100 nodes and track:

- total energy consumption
- collision count
- successful transmissions
- backoff count
- S-MAC sleep/listen duty-cycle effects

The PEGASIS simulations model wireless sensor routing where nodes form chains and pass aggregated data toward a sink node. The improved variant introduces node importance and energy-aware chain behavior.

## Run

Open MATLAB and run:

```matlab
cd src
protocol_comparison
```

For individual protocol experiments:

```matlab
csma_ca_simulation
smac_simulation
pegasis_original
pegasis_improved
```

Most scripts generate plots directly in MATLAB figures.

## Interview Framing

This project is best presented as a compact networking simulation portfolio piece: it shows protocol-level modeling, Monte Carlo experimentation, metric design, and energy-aware communication analysis. It pairs well with larger machine-learning projects because it demonstrates systems thinking outside pure model training.

## Tech Stack

MATLAB, wireless sensor networks, CSMA/CA, S-MAC, PEGASIS, energy modeling, Monte Carlo simulation.

