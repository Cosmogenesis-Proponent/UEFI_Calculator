# UEFI Calculator (x86-64 Assembly)

🇬🇧 **A bare-metal calculator that operates at the UEFI level—before the OS even boots—written 100% in x86-64 assembly language with the help of AI.**

🇷🇺 **Калькулятор, который работает на уровне UEFI до запуска ОС. Написан на 100% на Assembly x86-64 с помощью ИИ.**

---

## Features / Возможности
* **Basic Arithmetic / Базовая арифметика:** Supports addition (`+`), subtraction (`-`), multiplication (`*`), and division (`/`). / Поддерживает сложение (`+`), вычитание (`-`), умножение (`*`) и деление (`/`).
* **Pre-Boot Execution / Работа до загрузки ОС:** Runs directly in the UEFI environment without requiring an operating system. / Запускается напрямую в среде UEFI без установленной операционной системы.
* **Pure Assembly / Чистый ассемблер:** Written entirely in x86-64 assembly language. / Полностью написан на языке ассемблера x86-64.

---

## Requirements / Требования
* **UEFI Firmware Only / Только режим UEFI:** This calculator is designed exclusively for **UEFI** mode and **will not work in Legacy (BIOS) / CSM mode**. / Калькулятор создан исключительно для режима **UEFI** и **не будет работать в режиме Legacy (BIOS) / CSM**.
* **x86-64 Architecture / Архитектура x86-64:** 64-bit Intel or AMD processor. / 64-битный процессор Intel или AMD.
* **Secure Boot Disabled / Отключенный Secure Boot:** Required to run unsigned `.efi` binaries. / Необходимо для запуска неподписанных `.efi`-файлов.

---

## How to Run / Как запустить

### Real Hardware (USB Flash Drive) / На реальном ПК (через флешку)
1. Download `asm_calculator.tar.gz` from the **[Releases](../../releases)** page. / Скачайте `asm_calculator.tar.gz` со страницы **[Releases](../../releases)**.
2. Format a USB flash drive as **FAT32**. / Отформатируйте флешку в **FAT32**.
3. Extract the archive to the root of the USB drive so the file path is `\EFI\BOOT\BOOTX64.EFI`. / Распакуйте архив в корень флешки, чтобы получился путь `\EFI\BOOT\BOOTX64.EFI`.
4. Ensure **UEFI mode** is active (Legacy/CSM disabled) and **Secure Boot** is turned off in your firmware settings. / Убедитесь, что в настройках прошивки выбран режим **UEFI** (Legacy/CSM отключен), а **Secure Boot** выключен.
5. Reboot your PC, open the Boot Menu, and select the USB drive. / Перезагрузите ПК, откройте Boot Menu и выберите загрузочную флешку.
