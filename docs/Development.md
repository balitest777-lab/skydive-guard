# Сборка и проверка

Проект использует SwiftUI, AppKit и системные службы macOS. Сторонних пакетов нет. Нужны Mac с Apple Silicon, macOS 26 или новее и инструменты Xcode с SDK macOS 26. Все команды выполняются из корня проекта.

## Build on macOS

Use Apple Silicon, macOS 26+ and the macOS 26 SDK. No third-party packages are required. From the project root run the test and build commands below. The app is created under build. Run scripts/dmg.sh and then scripts/check-dmg.sh to build and verify the disk image. The default build is ad hoc signed. For public distribution, sign with Developer ID Application and complete Apple notarization. These scripts never publish files.

For optional offline voice tests use scripts/voice-test.sh with both US English and Russian dictation assets and the Samantha and Milena voices installed. The script generates test files and transcribes them locally. The microphone and Skydive are not used. For a UI exercise, run scripts/build.sh qa and open GuardSessionQA. Enable the timer, hide the panel and launch GuardMock twice, waiting for each session to finish. Keep three minutes for both runs. Use RU for the text run and EN for the voice run. Each begins with 40 seconds of idle time. Look for both PASS results in the temporary log described below. All mock targets and simulated permissions are excluded from the distribution build.

## Локальная сборка

```sh
./scripts/test.sh
./scripts/build.sh
```

Готовое приложение находится в папке `build/Skydive Guard.app`. Для сборки без сертификата используется локальная подпись. Она подходит для проверки на своём Mac. Установите копию в «Программы» перед включением автозапуска. Если рядом работает предыдущий Guard или Guard Key, новая версия приостановит защиту.

## Проверка без использования Skydive

`scripts/test.sh` проверяет логику отсчёта и разбора фраз, распознавание состояний интерфейса на тестовых строках, логику первого запуска, периоды, сброс журнала, сохранение итогов, часовой пояс Нью-Йорка и переключение RU / EN. Скрипт не отправляет задания и не запрашивает микрофон.

```sh
./scripts/build.sh qa
```

1. В папке build откройте GuardSessionQA. Эта версия реагирует только на GuardMock, имитирует переключатель входа в систему и не включает настоящий микрофон. Если окно скрыто, повторно откройте приложение. Оставьте три минуты, выберите RU и включите защиту.
2. Скройте окно. Откройте GuardMock. Тест передаст команду продления таймера, затем два одинаковых события сочетания внутри тестового процесса. Макет закроется. Через 40 секунд ожидания имитируется начало работы. Примерно через 50 секунд в файле `SkydiveGuard-QA-<PID>.log` во временной папке пользователя должна быть запись «result 1 PASS».
3. Переключите GuardSessionQA на EN, сохранив лимит в 3 минуты. Ещё раз откройте GuardMock. Оставьте тест без ввода на 235 секунд. Он моделирует 40 секунд ожидания, подключение и три минуты голосового сеанса. Проверьте «result 2 PASS» и в «Статистика» → «Сеансы» две строки с разными причинами. Макет имеет собственный резервный выход через 255 секунд.
4. Завершите GuardSessionQA через меню «Ещё». Проверка синтетических событий подтверждает работу обработчика. Отдельно проверяйте действие настоящего сочетания на собственном тестовом сеансе перед выпуском.

Проверить последние отчёты тестового приложения можно командой

```sh
ls -t "$TMPDIR"/SkydiveGuard-QA-*.log | head
```

Сценарий ./scripts/voice-test.sh создаёт 14 коротких аудиофайлов системными голосами Samantha и Milena, использует установленные на Mac модели диктовки en-US и ru-RU и сверяет распознанные команды. В том числе проверяет, что фразы с отрицанием не продлевают отсчёт. Это локальная проверка без доступа к микрофону и без запуска Skydive. Она не заменяет проверку с живой речью и фоновым шумом.

Для получения изображений интерфейса на чистых данных выполните `./scripts/preview.sh`. Изображения появятся в build. Копируйте в assets только проверенные снимки без личных данных.

## Образ диска

```sh
./scripts/dmg.sh
./scripts/check-dmg.sh
```

Первый скрипт собирает программу, добавляет ссылку на Applications и проверяет контрольную сумму DMG. Второй подключает образ только для чтения, проверяет подпись и сравнивает приложение и справку с локальной сборкой. Затем отключает образ.

Для сборки с сертификатом Developer ID Application укажите имя сертификата в переменной окружения DEVELOPER_ID перед запуском scripts/dmg.sh. Скрипт использует hardened runtime и разрешение audio-input. Учётные данные в репозиторий не входят. Скрипты не отправляют файл в Apple или на GitHub.

Для стабильного выпуска с Developer ID проверьте подписи, пройдите [нотаризацию Apple](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution), прикрепите полученный билет к DMG, повторите проверку и испытайте загрузку на отдельном Mac. Публикуйте контрольную сумму окончательного образа. Для каждого нового выпуска обновляйте номера в Info.plist и имя образа в скриптах.

## Область действия

В обычной сборке src/Target.swift сверяет идентификатор, имя исполняемого файла, подпись разработчика и живой экземпляр приложения. При смене идентификатора или подписи Skydive требуется новая проверка совместимости. Guard не управляет чужими окнами через эмуляцию ввода и не завершает процесс принудительно. Выход по команде зависит от того, выполнит ли Skydive пользовательскую инструкцию. Для выхода по ожиданию Guard отдельно проверяет состояние поля ввода после работы.

Для проверки без внешнего сервиса соберите `scripts/build.sh replay`. Запустите GuardIdleQA, включите таймер и опцию выхода через 10 секунд на вкладке «Автовыход», затем откройте GuardMock. После начала работы и возврата к пустому полю должно пройти 10 секунд до выхода. В журнале ожидается «Ожидание ввода». Повторите с другим языком. Режим replay подставляет тестовые статусы. Закрыть он может только GuardMock.
