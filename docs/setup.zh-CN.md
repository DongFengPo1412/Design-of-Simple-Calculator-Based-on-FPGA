# FPGA Calculator — 部署与操作

**简体中文** · [English](setup.en.md) · [日本語](setup.ja.md) · [项目首页](../README_ZH.md)

<a id="open"></a>

## 选择与打开工程

1. 主要版本打开 [project_3.xpr](../integer_calculator_buzzer/project_3.xpr)，检查器件 `xc7a35tftg256-1`、顶层 `Caculator`、活动文件 `caculator.v`。
2. 活动引脚文件为 [Con_Caculator.xdc](../integer_calculator_buzzer/project_3.srcs/constrs_1/new/Con_Caculator.xdc)。当前没有 `create_clock`；按真实板卡晶振和电路核对后补充时钟约束。
3. 浮点 [cacu.xpr](../float_calculator_ieee754/cacu.xpr) 顶层为 `Top`，是未完成实验。其 XDC 为空，不应直接生成并下载比特流。
4. 74HC595 目录没有独立 `.xpr` 或完整引脚约束，需要先解决顶层缺口后建立独立工程。不要把全部 `.v` 混合加入主版本。

<a id="pins"></a>

## 主版本引脚核对

| 信号 | 约束引脚（按向量从 0 向高位） |
| --- | --- |
| `clk` | D4 |
| `col[0:3]` | T10、R11、T12、R12；下拉 |
| `row[0:3]` | K3、M6、P10、R10 |
| `seg[0:7]` | P11、N12、L14、K13、K12、P13、M14、L13 |
| `DIG[0:5]` | N11、N14、N13、M12、H13、G12 |
| `buzzer`、`sw1`、`sw2` | L2、F3、H4 |

表格仅转录仓库约束，不代表任意 Artix-7 板卡都兼容。下载前核对电平、有效极性、时钟和真实连线。

<a id="validate"></a>

## 验证顺序

先运行 `tb_calculator`。两个开关都关闭时，逐键输入 `1 1 + 2 2 =` 得到 3，输入 `1 2 + 2 3 =` 得到 35。再输入 `8 + 2 =`，每个数字键长按一次。只开 `sw1` 得到 90，只开 `sw2` 得到 30，同时开启得到 110。上板前另行核对运行时复位与时序约束。

Icarus Verilog 13.0 自检覆盖 9,900 组商和余数（`a=0–99`，`b=1–99`）、小数位、零除、负差值、清零、启动、分频和蜂鸣器边界。逐位扫描确认 `50 × 40 = ÷ 2 =` 显示 `1000`。溢出显示 `E`，除零保留独立错误标志，两种情况都需清零后才能继续。连算 `2 − 8 = × 0 =` 显示零且不带负号。连算沿用整数商，因此 `7 ÷ 2 = × 2 =` 得到 `6`。

<a id="next"></a>

## 复现条件与后续

先确认板卡晶振及主时钟/派生时钟约束，再进行综合与板端验证。74HC595和IEEE754仍是未完成实验；没有把实验缺项包装成主版本完成内容。

[自检](../tests/tb_calculator.v)已加入主项目sim_1并设置为tb_calculator行为仿真顶层；旧松散测试与两个实验目录仍保留，未作为通过结果。

## 维护修订与RTL自检


```shell
iverilog -g2012 -s tb_calculator -o "$BUILD_DIR/calculator.vvp" integer_calculator_buzzer/project_3.srcs/sources_1/new/caculator.v tests/tb_calculator.v
vvp "$BUILD_DIR/calculator.vvp"
```

先安装[Icarus](https://steveicarus.github.io/iverilog/usage/installation.html)，将BUILD_DIR设为已创建的外部输出目录。
