# QUBE-Servo 3: Modeling and Hybrid Control of a Rotary Inverted Pendulum

**MATLAB / Simulink · System Identification · Nonlinear Control · Optimal Control**

Academic project — Control Lab, University of Naples Federico II, 2026  
Author: Dario Di Francesco

## Overview

This project addresses swing-up and upright stabilization of an underactuated rotary inverted
pendulum using the virtual Quanser QUBE-Servo 3 in Quanser Interactive Labs (QLabs).
The work covers physical modeling, data-driven parameter estimation, discrete-time controller
design, nonlinear inverse dynamics, hybrid switching and evaluation of recorded virtual trials.

**Scope:** All experimental results refer to the virtual QLabs environment. No physical
QUBE-Servo 3 was tested.

## Video Demonstrations

The following recordings demonstrate the hybrid control
architecture in Quanser Interactive Labs (QLabs).

### Energy-Based Swing-Up and LQR D3 Balancing

Nonlinear energy-based swing-up, hysteretic switching
and discrete-time LQR stabilization at 500 Hz.


https://github.com/user-attachments/assets/57b24085-bc18-41be-9011-706ac964acb3



### Energy-Based Swing-Up and Original LQI Balancing

Comparison using the original LQI-derived balancing gains
under the same swing-up and switching architecture.


https://github.com/user-attachments/assets/d1ddaa6c-5c15-46dd-ac92-6962cd138fd6


Both demonstrations were conducted in a virtual environment,
not on physical hardware.

## Engineering workflow

1. **Nonlinear modeling:** derive the coupled two-degree-of-freedom mechanical equations
   using Euler–Lagrange mechanics and incorporate a reduced DC-motor model.
2. **System identification:** estimate four equivalent model parameters with weak-form
   least-squares regression and Savitzky–Golay velocity estimation. Use runs 3–6 of the
   eight-run design dataset for the selected fit, runs 1–2 for diagnostics and runs 7–8
   for held-out prediction checks. Compare with a nominal-inertia variant.
3. **Linearization and optimal control:** linearize at both equilibria, assess
   controllability and observability, and design a discrete voltage-input LQR using a
   2 ms sampling period (500 Hz). Evaluate sensitivity to input gain and sample delay
   on a finite grid.
4. **Nonlinear swing-up:** use turning-point energy estimates, bounded energy pumping,
   arm recentering and nonlinear inverse dynamics to command motor voltage.
5. **Hybrid control:** switch between swing-up and LQR balancing using state-dependent
   hysteresis, a ±10 V command limit and an arm-angle trial-stop condition.
6. **Validation:** document 26 swing-up tuning trials and a 12-run comparison of
   the final LQR D3 gains against gains derived from the initial LQI design.

## Results

### System identification

Held-out angle prediction errors for the October 20, 2026 design dataset, using torque
reconstructed from recorded virtual motor current:

| Model | Arm RMSE, run 7 | Arm RMSE, run 8 | Pendulum RMSE, run 7 | Pendulum RMSE, run 8 |
|---|---:|---:|---:|---:|
| Fitted B1 | 0.632° | 0.689° | 0.134° | 0.169° |
| Nominal-inertia variant | 2.572° | 4.631° | 0.939° | 1.163° |

![Held-out angle predictions](docs/figures/held-out-predictions.png)

The estimates improve prediction in these small-pulse tests, but pendulum damping remains
unreliably identified. These tests do not validate the full voltage-to-motion chain.

### Swing-up and balancing

![Swing-up tuning history](docs/figures/swing-up-tuning.png)

![Full FB18 sequence: swing-up, capture and balancing](docs/figures/fb18-swing-up-and-balance.png)

In FB18, the controller switched to LQR after 3.242 s and retained balancing until the end of
the approximately 10 s recording.

### Comparison of balancing gains

| Metric | LQR D3 | Initial LQI-derived gains |
|---|---:|---:|
| First balancing hold retained to the end | 6/6 | 4/6 |
| Post-transient commanded RMS voltage (held runs) | 0.171–0.179 V | 7.21–7.35 V |
| Near-limit command samples (held runs, post-transient) | 0% | 25.7–27.9% |
| Maximum absolute pendulum error in the final 2 s (held runs) | 0.176° | 0.527° |

![Comparison of recorded QLabs trials](docs/figures/lqr-vs-original-lqi.png)

The comparison evaluates specific gain vectors; the original LQI design had effectively
zero integral gain and was not independently retuned. The campaigns were not paired or
randomized. RMS voltage is a command metric, not measured electrical energy.

## Repository layout

The original source directories and filenames are preserved to retain their relative references.

| Directory | Contents |
|---|---|
| `1_identificazione/` | Parameter identification, nominal parameters and acquisition scripts |
| `2_modello_linearizzazione/` | Nonlinear model, offline Simulink models and linearization scripts |
| `3_controllo/` | LQR design, swing-up and switching functions, and LQI comparison source |
| `4_risultati/` | Result analysis scripts and archived CSV summaries |
| `docs/figures/` | Selected plots from the academic presentation |

## Reproduction status and requirements

This is a **portfolio draft**, not a complete runnable release. The original academic project
uses MATLAB/Simulink R2025b and Control System Toolbox; new QLabs acquisitions additionally
require a licensed QUARC/QLabs environment. The full original workflow uses `START_TUTTO` in
MATLAB to replay archived data, run model comparisons and recompute metrics without opening
QLabs. It clears the base workspace, closes figures and writes generated output. The draft
omits raw simulation recordings and QLabs-linked Simulink models pending privacy and
redistribution review, so this full entry point is not expected to run here. The original Italian
`LEGGIMI.txt` files document the full academic delivery, not the current draft's completeness.

## Limitations

- No physical hardware validation.
- Effective model parameters are not independently validated physical properties; pendulum
  damping and large-angle dynamics remain uncertain.
- Delay and input-gain sensitivity were assessed at finite tested points, not as a formal robust
  stability guarantee.
- The results do not prove global stability or capture from arbitrary initial conditions.

## Attribution and availability

This is an academic Control Lab project. MATLAB, Simulink, QUARC, Quanser QLabs and
QUBE-Servo 3 are third-party products. Their software and proprietary assets are not included
in this portfolio draft. The included plots reproduce the author's documented QLabs results
from the project presentation. Redistribution rights for all retained material must be
confirmed by the author before making the repository public. No open-source license has
been assigned in this draft.
