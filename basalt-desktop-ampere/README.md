# Basalt Desktop Ampere — Windows x64 (SM 8.6)

Экспериментальный порт **Manager** официального Basalt Desktop v0.1.2 (MIT) под движок
[dunkman/Basalt-Ampere](https://github.com/dunkman/Basalt-Ampere).
Нативный Desktop устанавливается отдельно из официального релиза:
https://github.com/jesdga95/basalt-desktop/releases/tag/v0.1.2

Этот пакет не устанавливает чужие модифицированные CUDA-ядра. Он адаптирует Rust-менеджер,
который управляет уже готовыми Ampere-релизами. Исходный commit Desktop:
`a1b2a130069a61c42b9f7fa9da4bca769878e4a1`.
Первичный движок: `v0.11.0-ampere.4`, NVIDIA R580+.

## Быстрый запуск (архив из GitHub Actions)

1. Распакуй **весь** архив в одну папку. В нём должны быть
   `basalt-manager-ampere.exe`, `manager-build.txt` и `manager-sha256.txt`.
   Если exe отсутствует, это исходный комплект, для которого понадобится локальная сборка (см. ниже).
2. Установи официальный Basalt Desktop **0.1.2**, если ещё не установлен.
3. Проверь наличие свежих GitHub CLI и uv. Если их нет:

   ```powershell
   winget install --id GitHub.cli -e
   winget install --id astral-sh.uv -e
   ```

   Открой новый PowerShell. Если GitHub CLI не авторизован, войди:

   ```powershell
   gh auth login --hostname github.com --web
   ```

   Авторизация нужна GitHub CLI для получения и проверки аттестации сборки движка;
   скрипт не копирует твои токены и не отключает проверку подписей.
4. Останови службы существующего Basalt Hub (чтобы две LLM не заняли VRAM одновременно).
5. Запусти `Start.cmd`. Первый запуск установит только движок (если его ещё нет в новом
   профиле) и окружение uv. При наличии готового Manager из Actions Rust/MSVC не нужны.
6. В Desktop выбери подключение к **другому компьютеру**, ручной адрес
   `127.0.0.1:17443` и девятизначный код из терминала. Это софт на твоём же компьютере,
   а не внешний сервер. Не выбирай This computer — этот пункт запускает штатный Blackwell Manager.
7. Во вкладке Engine проверь импортированный конфиг, запусти сервер. При первом запуске Manager
   может скачать cuBLAS (~404 МБ) из NVIDIA, с проверкой SHA-256.
8. Остановить: сначала Stop Engine в интерфейсе, затем `Stop.cmd`.

Если интерфейс не открылся автоматически, запусти с полным путём к **установленному** Desktop:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Start-Basalt-Desktop-Ampere.ps1 -DesktopExe "C:\путь\basalt-desktop.exe"
```

Таким способом Desktop запускается с отдельным профилем. Если путь не указан, скрипт ищет
в нескольких стандартных папках, но расположение Velopack может отличаться.

## Твоя конфигурация

- Основная карта: RTX 3080 10 ГБ. Дополнительная: RTX 3060 12 ГБ.
- Скрипт определяет реальные номера через nvidia-smi и выставляет `gpu-mode: peer`.
  На твоём текущем ПК это ожидаемо `gpu: "1,0"`, но индексы не захардкожены.
- При первом запуске читается `E:\Basalt-Hub\basalt_hub.json`. Конфиг версии 2 с одним
  существующим абсолютным путём к модели переносится в новый профиль; параметры модели,
  engine и безопасные параметры сервера сохраняются, общие writable cache/dump paths убираются.
  Папка скачанной модели регистрируется в Manager как read-only. Модели не копируются и не скачиваются повторно.
- Несовместимый конфиг не перезаписывается: можно использовать `-SkipHubImport` и настроить модель в Desktop вручную.
- Директория по умолчанию: `E:\Basalt-Desktop-Ampere` (в отсутствие E: — %LOCALAPPDATA%).
- Manager слушает только 127.0.0.1:17443; движок только 127.0.0.1:18081.
- Существующие Hub, его конфиг, модели и чат-хранилища не модифицируются.
- Не запускай оба вычислительных движка одновременно, если не хватает VRAM.
- Можно передать уже скачанный оригинальный release ZIP через `-EngineArchive "D:\...zip"`;
  его SHA-256 и SLSA-аттестация проверяются так же, как при новой загрузке.

## Локальная сборка (если нет CI exe)

Установи Git, Rustup stable, CMake и Visual Studio 2022 Build Tools с workload Desktop
development with C++ (MSVC x64 + Windows SDK). NASM можно установить отдельно,
для aws-lc используется механизм предсобранных x64 объектов.

```powershell
winget install --id Git.Git -e
winget install --id Rustlang.Rustup -e
winget install --id Kitware.CMake -e
winget install --id Microsoft.VisualStudio.2022.BuildTools -e --override "--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
```

Открой новый PowerShell и вызови `Start.cmd`. Сборка использует точный исходный commit,
накладывает patch, выполняет два Ampere-specific теста и компилирует только Manager.
`-BuildOnly` собирает без запуска/загрузки движка. `-Rebuild` явно пересобирает Manager.

## Что изменено

- Cargo feature `ampere` (без неё остаётся оригинальное поведение upstream).
- Проверка платформы: Windows/Linux x64 + реальный SM 8.6, не подмена compute capability.
- Только подходящие официальные архивы форка Basalt-Ampere; отдельная проверка их
  GitHub Actions SLSA provenance по конкретному репозиторию, workflow и git tag,
  плюс SHA-256/размер. При ошибке проверка не обходится. Стандартная проверка Minisign
  для upstream сохранена в stock feature.
- Учитываются обе Ampere-карты; RTX 3080 идёт раньше RTX 3060 для планов.
- Удалён Blackwell-only приоритет native quant при выборе pack. Реальный GPU plan
  движка по-прежнему определяет fit. Рекомендованные setup оригинального Desktop
  могут быть однокарточными; импорт существующего Hub сохраняет peer-настройку.
- Менеджер остаётся совместим с протоколом Desktop v0.1.2, pairing и TLS сохранены.
- Этот порт предназначен для SM 8.6, не для A100/SM 8.0, Ada/SM 8.9 или Blackwell.

## Проверка и диагностика

Ожидаемая проверка на Windows runner: компиляция Rust, Ampere-specific unit tests
(проверка допустимого архива/SM и порядка двух GPU), синтаксис PowerShell.
Это не тест на реальном NVIDIA GPU и не подтверждение скорости в tok/s.
Если импортированный конфиг содержит параметры более нового движка, Manager может
показать ошибку schema check; исправляй копию в новом профиле, не Hub.
Если Desktop обновится за пределы 0.1.2, возможна несовместимость протокола;
для первой проверки оставайся на 0.1.2.

Логи: `manager-*.log`, `manager-*.err.log` в отдельной директории Ampere Desktop.
Не публикуй `manager\owner.token`, device tokens, TLS private key или GitHub credentials.

Оригинальные исходники и лицензия: https://github.com/jesdga95/basalt-desktop
Автор upstream: Jesús Gulfo, MIT License (см. LICENSE).
