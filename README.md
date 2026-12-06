# UEFI Calculator (x86-64 Assembly)

🇬🇧 **A bare-metal calculator operating at the UEFI level, written 100% in x86-64 assembly with AI assistance.**  
🇷🇺 **Калькулятор для уровня UEFI (до загрузки ОС), написанный на 100% на Assembly x86-64 с помощью ИИ.**  
🇨🇳 **完全使用 x86-64 汇编语言并在 AI 辅助下编写的 UEFI 裸机计算器。**  
🇹🇼 **完全使用 x86-64 組合語言並在 AI 輔助下編寫的 UEFI 裸機計算機。**

---

## Features / Возможности / 功能特色

* **Arithmetic & Parentheses / Арифметика и скобки / 四则运算与括号 / 四則運算與括號:** Supports `+`, `-`, `*`, `/`, negative numbers, precedence (`10+5*9 = 55`), and nested parentheses `((2+3)*4)`.
* **Controls / Управление / 交互控制 / 互動控制:** Line editing via `Backspace` and clean exit to UEFI firmware via `Esc`.
* **Environment / Среда / 运行环境 / 運行環境:** Runs directly before OS boot in pure UEFI mode (~2 KB across 4 FASM modules: `main.asm`, `console.asm`, `input.asm`, `parser.asm`).

---

## Requirements / Требования / 系统要求 / 系統需求

* **UEFI Only:** Requires UEFI mode (Legacy/CSM disabled) and **Secure Boot disabled** to run unsigned `.efi` binaries on an `x86-64` processor.

---

## How to Run / Как запустить / 运行方法 / 執行方法

### Real Hardware (USB Flash Drive) / На флешке / 实体机（U 盘）

1. **Download:** Get `asm_calculator.tar.gz` from the [Releases](../../releases) page.
2. **Format:** Format a USB drive as **FAT32**.
3. **Extract:** Place files in the root directory so the binary is at `\EFI\BOOT\BOOTX64.EFI`.
4. **Boot:** Disable Secure Boot, enable UEFI mode, and select the USB drive from your PC's Boot Menu.

---

## Building from Source / Сборка / 从源码编译 / 從原始碼編譯

```bash
fasm main.asm BOOTX64.EFI
```
