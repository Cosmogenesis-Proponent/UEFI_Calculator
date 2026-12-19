# UEFI Assembly Calculator (x86-64 FASM)

🇬🇧 [English](#-english) | 🇷🇺 [Русский](#-русский) | 🇨🇳 [简体中文](#-简体中文) | 🇹🇼 [繁體中文](#-繁體中文)

---

## 🇬🇧 English

A bare-metal x86-64 UEFI calculator written purely in **FASM (Flat Assembler)** that runs directly in the UEFI environment before the operating system boots.

### ✨ Features
* **Basic Arithmetic:** Addition (`+`), subtraction (`-`), multiplication (`*`), division (`/`), and unary signs (`+`, `-`).
* **Operator Precedence & Parentheses:** Full support for nested parentheses `(...)`, implicit multiplication (`2x`, `2(3 + 4)`), and standard math precedence (`(...)` -> unary `+/-` -> `!` -> `*`/`/` -> `+`/`-`).
* **Exact Fraction Arithmetic:** Automatic fraction reduction using the Greatest Common Divisor (GCD) without premature integer truncation (e.g., `10 / 4 = 5/2`).
* **Factorials (`!`):** Supports integer factorials from `0!` up to `20!` with proper unary precedence (`-3! = -6`, `(6/2)! = 6`).
* **Linear Equation Solver:** Solves single-variable linear equations (`x - 9 = 1`, `2x - 10 = x + 5`, `(2x + 4)/3 = (x - 1)/2`), including infinite/no-solution detection.
* **64-bit Overflow & Error Protection:** Detects division by zero, mismatched parentheses, 64-bit signed integer overflow, and unsupported non-linear expressions (`x^2`, division by `x`).
* **UEFI Native Controls & Stability:**
  * `Backspace` / `Delete` for line editing and `Esc` to cleanly exit back to the OS boot loader.
  * Disables the 5-minute UEFI Watchdog Timer to prevent unexpected forced exits during idle periods.
  * Uses `BootServices->WaitForEvent` for zero-CPU-overhead keyboard polling and resets the input buffer on startup.

### 📋 Requirements
* **Architecture:** 64-bit x86-64 (AMD64 / Intel 64) processor.
* **Firmware:** UEFI 2.x compatible firmware (Legacy BIOS / CSM-only systems are not supported).
* **Secure Boot:** Must be **disabled** in UEFI/BIOS settings (unless you sign `BOOTX64.EFI` with your own enrolled keys).
* **Storage:** A FAT32-formatted USB flash drive or EFI System Partition (ESP).
* **Build Tool / Emulator (Optional):** [FASM 1.73+](https://flatassembler.net) for compiling from source; QEMU + OVMF for virtual testing.

### 🛠️ Building & Running
Compile using FASM:

    fasm main.asm BOOTX64.EFI

Place `BOOTX64.EFI` into `/EFI/BOOT/` on a FAT32 drive or test it in QEMU with OVMF.

---

## 🇷🇺 Русский

Калькулятор для среды **UEFI (x86-64)**, написанный на чистом ассемблере **FASM (Flat Assembler)** и работающий напрямую на уровне прошивки до запуска операционной системы.

### ✨ Возможности
* **Базовая арифметика:** Сложение (`+`), вычитание (`-`), умножение (`*`), деление (`/`) и унарные знаки (`+`, `-`).
* **Приоритет операций и скобки:** Поддержка вложенных скобок `(...)`, неявного умножения (`2x`, `2(3 + 4)`) и математического порядка вычислений (`(...)` -> унарные `+/-` -> `!` -> `*`/`/` -> `+`/`-`).
* **Точная работа с дробями:** Автоматическое сокращение дробей по НОД (алгоритм Евклида) без потери точности при промежуточных расчётах (например, `10 / 4 = 5/2`).
* **Факториалы (`!`):** Вычисление факториалов целых чисел от `0!` до `20!` с корректным приоритетом унарного минуса (`-3! = -6`, `(6/2)! = 6`).
* **Решение линейных уравнений:** Поддержка уравнений с одной переменной `x` (`x - 9 = 1`, `2x - 10 = x + 5`, `(2x + 4)/3 = (x - 1)/2`), включая определение случаев «нет решений» и «бесконечно много решений».
* **Защита от ошибок и переполнений:** Проверка деления на ноль, непарных скобок, переполнения 64-битных целых чисел (`int64`) и неподдерживаемых нелинейных выражений (`x^2`, деление на `x`).
* **Стабильность и управление в UEFI:**
  * Редактирование ввода через `Backspace` / `Delete` и выход в меню загрузки / ОС по нажатию `Esc`.
  * Отключение 5-минутного сторожевого таймера (UEFI Watchdog Timer) для предотвращения самопроизвольного вылета в ОС при простое.
  * Ожидание нажатий клавиш через `BootServices->WaitForEvent` без загрузки процессора на 100% и сброс буфера клавиатуры при запуске.

### 📋 Требования для запуска
* **Архитектура:** 64-битный процессор x86-64 (AMD64 / Intel 64).
* **Прошивка:** Материнская плата с поддержкой **UEFI 2.x** (устаревший режим Legacy BIOS без UEFI не поддерживается).
* **Secure Boot:** Должен быть **отключён** в настройках UEFI/BIOS (если вы не подписываете `BOOTX64.EFI` собственным сертификатом).
* **Носитель:** USB-флешка или системный раздел EFI (ESP), отформатированный в **FAT32**.
* **Для сборки и тестов (опционально):** Компилятор [FASM 1.73+](https://flatassembler.net); эмулятор QEMU + прошивка OVMF.

### 🛠️ Сборка и запуск
Скомпилируйте проект с помощью FASM:

    fasm main.asm BOOTX64.EFI

Поместите файл `BOOTX64.EFI` в папку `/EFI/BOOT/` на FAT32-носителе или запустите в QEMU с прошивкой OVMF.

---

## 🇨🇳 简体中文

一款纯 **FASM (Flat Assembler)** 编写的 **x86-64 UEFI** 裸机计算器，可在操作系统启动前直接运行于 UEFI 固件环境中。

### ✨ 主要功能
* **基础四则运算：** 支持加法 (`+`)、减法 (`-`)、乘法 (`*`)、除法 (`/`) 以及正负号 (`+`, `-`)。
* **运算优先级与括号：** 支持多层嵌套括号 `(...)`、隐式乘法（如 `2x`、`2(3 + 4)`）以及标准数学优先级（`(...)` -> 正负号 `+/-` -> `!` -> `*`/`/` -> `+`/`-`）。
* **精确分数运算：** 基于最大公约数（GCD / 欧几里得算法）自动约分，避免过早整除导致精度丢失（例如 `10 / 4 = 5/2`）。
* **阶乘运算 (`!`)：** 支持 `0!` 到 `20!` 的整数阶乘，并正确处理负号优先级（如 `-3! = -6`，`(6/2)! = 6`）。
* **一元一次方程求解：** 支持求解含未知数 `x` 的线性方程（如 `x - 9 = 1`、`2x - 10 = x + 5`、`(2x + 4)/3 = (x - 1)/2`），并可识别无解及无穷多解的情况。
* **64 位溢出与错误保护：** 自动检测除以零、括号不匹配、64 位有符号整数溢出以及不支持的非线性表达式（如 `x^2` 或分母含 `x`）。
* **UEFI 原生控制与稳定性：**
  * 支持 `Backspace` / `Delete` 删除字符，按 `Esc` 键可安全退出并返回操作系统引导程序。
  * 启动时禁用 5 分钟 UEFI 看门狗定时器（Watchdog Timer），防止长时间静置时意外跳转至操作系统。
  * 使用 `BootServices->WaitForEvent` 监听键盘事件（避免 CPU 满载），并在启动时清空键盘缓冲区。

### 📋 运行要求
* **处理器架构：** 64 位 x86-64（AMD64 / Intel 64）处理器。
* **固件环境：** 支持 **UEFI 2.x** 的主板固件（不支持纯传统 Legacy BIOS 模式）。
* **安全启动（Secure Boot）：** 需在 UEFI/BIOS 设置中**关闭**（除非使用自定义密钥对 `BOOTX64.EFI` 进行签名）。
* **存储介质：** 格式化为 **FAT32** 的 U 盘或 EFI 系统分区（ESP）。
* **编译与测试工具（可选）：** [FASM 1.73+](https://flatassembler.net) 汇编器；QEMU + OVMF 虚拟机固件。

### 🛠️ 编译与运行
使用 FASM 编译生成 EFI 可执行文件：

    fasm main.asm BOOTX64.EFI

将生成的 `BOOTX64.EFI` 放入 FAT32 分区的 `/EFI/BOOT/` 目录，或使用 QEMU + OVMF 进行测试。

---

## 🇹🇼 繁體中文

一款使用純 **FASM (Flat Assembler)** 編寫的 **x86-64 UEFI** 裸機計算機，可在作業系統啟動前直接運行於 UEFI 韌體環境中。

### ✨ 主要功能
* **基礎四則運算：** 支援加法 (`+`)、減法 (`-`)、乘法 (`*`)、除法 (`/`) 以及正負號 (`+`, `-`)。
* **運算優先級與括號：** 支援多層巢狀括號 `(...)`、隱式乘法（如 `2x`、`2(3 + 4)`）以及標準數學優先級（`(...)` -> 正負號 `+/-` -> `!` -> `*`/`/` -> `+`/`-`）。
* **精確分數運算：** 透過最大公因數（GCD / 歐幾里得演算法）自動約分，避免過早整除造成精度遺失（例如 `10 / 4 = 5/2`）。
* **階乘運算 (`!`)：** 支援 `0!` 至 `20!` 的整數階乘，並正確處理負號優先級（如 `-3! = -6`，`(6/2)! = 6`）。
* **一元一次方程式求解：** 支援求解含未知數 `x` 的線性方程式（如 `x - 9 = 1`、`2x - 10 = x + 5`、`(2x + 4)/3 = (x - 1)/2`），並可辨識無解與無限多解的情況。
* **64 位元溢位與錯誤保護：** 自動偵測除以零、括號不匹配、64 位元有號整數溢位，以及不支援的非線性運算式（如 `x^2` 或分母含 `x`）。
* **UEFI 原生控制與穩定性：**
  * 支援 `Backspace` / `Delete` 刪除字元，按下 `Esc` 鍵可安全退出並返回作業系統開機載入程式。
  * 啟動時停用 5 分鐘 UEFI 看門狗計時器（Watchdog Timer），防止長時間閒置時意外跳轉至作業系統。
  * 使用 `BootServices->WaitForEvent` 等待鍵盤事件（避免 CPU 滿載），並在啟動時重設鍵盤緩衝區。

### 📋 執行需求
* **處理器架構：** 64 位元 x86-64（AMD64 / Intel 64）處理器。
* **韌體環境：** 支援 **UEFI 2.x** 的主機板韌體（不支援純傳統 Legacy BIOS 模式）。
* **安全開機（Secure Boot）：** 需在 UEFI/BIOS 設定中**停用**（除非使用自訂金鑰對 `BOOTX64.EFI` 進行簽章）。
* **儲存媒體：** 格式化為 **FAT32** 的 USB 隨身碟或 EFI 系統磁碟分割（ESP）。
* **編譯與測試工具（選用）：** [FASM 1.73+](https://flatassembler.net) 組譯器；QEMU + OVMF 虛擬機韌體。

### 🛠️ 編譯與執行
使用 FASM 編譯產生 EFI 執行檔：

    fasm main.asm BOOTX64.EFI

將產生的 `BOOTX64.EFI` 放入 FAT32 磁碟區的 `/EFI/BOOT/` 目錄，或使用 QEMU + OVMF 進行測試。
