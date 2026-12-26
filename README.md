# FPGA Calculator

A Verilog course project covering keypad input, integer arithmetic, multiplexed display, and key tones, with separate serial-display and floating-point experiments.

[简体中文](README_ZH.md) · **English** · [日本語](README_JA.md)

**Explore:** [Technical notes](docs/technical-notes.en.md) · [Setup and operation](docs/setup.en.md)

The main implementation is an integer calculator driven by keypad input. Two exploratory variants are also archived. Their integration gaps are documented separately; combining their modules would describe a system that the repository does not currently implement. Vivado file sets and actual connections define the scope.

## Project variants

| Directory | Source content | Status |
| --- | --- | --- |
| `integer_calculator_buzzer` | Entry states, four arithmetic operations, six-digit display, key tones | Main course implementation; RTL self-tests passed. Board-level startup and timing remain unverified |
| `integer_calculator_74hc595` | Debouncing, shift-add multiplication, shift-subtract division, Double Dabble, serial driver | Incomplete top-level integration |
| `float_calculator_ieee754` | Floating-point format and ALU state-machine experiments | Unfinished conversion, division, and wiring; not a complete IEEE 754 FPU |

Both `.xpr` files target `xc7a35tftg256-1`. No current utilization or timing report supports the former resource or maximum-frequency claims.

## Main implementation

```mermaid
flowchart LR
 K[4 x 4 keypad] --> S[Row scan and button sampling]
 S --> C[Decimal entry and operation state]
 C --> A[Integer arithmetic]
 A --> V[Six digit multiplexed display]
 S --> B[Key dependent buzzer tones]
```

The main RTL file set contains only `caculator.v`, with top module `Caculator`. It includes clock division, scanning, calculation, display, and buzzer modules. Algorithms in other directories are separate experiments.

## Engineering content

- 4×4 row/column scanning, low-rate button sampling, decimal/operator entry states, and clear.
- Two-digit operands, result display and experimental fractional digits for division. Leave `sw1` (first operand) and `sw2` (second) off for normal entry. With both off, `1 1 + 2 2 =` gives `3` even if you release the key between presses. With both on, holding each digit of `8 + 2` can enter `88 + 22` and yield 110.
- Six-digit multiplexing and key-dependent buzzer tones.
- Separate arithmetic handshakes, BCD conversion, and serial shifting experiments, including their missing connections.

[Implementation notes](docs/technical-notes.en.md#baseline) explain module roles, arithmetic limits, and clock calculations. Source presence is distinguished from measured operation.

## Hardware material

![Historical FPGA calculator demonstration](docs/images/demo_fpga_board_calc_25s.jpg)

The course screenshot preserves the physical demonstration context. It does not establish that all three current source variants have been programmed and tested.

## Repository and use

```text
integer_calculator_buzzer/
  project_3.xpr
  project_3.srcs/sources_1/new/caculator.v
  project_3.srcs/constrs_1/new/Con_Caculator.xdc
integer_calculator_74hc595/
  src/   # top, keypad, arithmetic, BCD, display and shift driver
  sim/
float_calculator_ieee754/
  cacu.xpr
  cacu.srcs/sources_1/new/
docs/
  images/
  technical-notes.*.md
  setup.*.md
```

Read the [project and validation guide](docs/setup.en.md) first. The main project records Vivado 2024.1.2; the floating-point project records 2024.1. These are saved project versions, not a guarantee of compatibility with every tool release.

## Verification and credits

Icarus Verilog 13.0 checks 9,900 quotient/remainder pairs (`a=0–99`, `b=1–99`), fractional digits, division by zero, signed subtraction, clear, startup, divider and buzzer boundaries. The scan test reads `1000` after `50 × 40 = ÷ 2 =`. An out-of-range result displays `E`. Division by zero keeps its own error indicator. Both errors block further operations until cleared. `2 − 8 = × 0 =` displays unsigned zero. Chaining uses the integer quotient, so `7 ÷ 2 = × 2 =` gives `6`. The keypad ignores `=` until a right operand is entered, so `8 = + 2 =` gives `10`. Changing the operator clears the right operand. In the matrix keypad simulation, `9 + 34 − 1 =` evaluates `9 − 1` and displays `8`.

Next steps include runtime reset and clock constraints. Earlier project material lists Chaoran Liu and Fanzhang Li; source alone does not establish their individual module ownership. See [LICENSE](LICENSE); external material requires separate provenance and rights checks.

## Maintenance and RTL self-tests

The 2026-10 buzzer-version fixes widen the remainder to seven bits, guard division/modulo by zero, and update op when a new operator follows a result. Calculation state, scan count, divider output and buzzer count have explicit initial values; clear resets result/remainder. Divider half-period endpoints are corrected, zero frequency disables output, and startup does not request a tone without a key.
