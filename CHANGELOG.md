# Changelog · Изменения

## 2.0 beta 6

- The new rule asks Skydive to trigger Guard directly after checking a result that will remain available. Replace any previous Guard rule in Skydive settings. Idle exit defaults to off on new installations. Existing explicit choices are retained.
- Для выхода после проверки результата Skydive получает прямую команду без поиска кнопки на экране. Замените прежнее правило Guard в настройках Skydive. У новых пользователей выход по пустому полю выключен. Явный выбор пользователя сохраняется при обновлении.

## 2.0 beta 5

- Guard checks the microphone stream and retries if Bluetooth interrupts it. Try “Add ten seconds” on the Voice tab with Skydive closed. This test leaves the timer and usage history untouched.
- Guard проверяет поступление звука и пробует восстановить соединение при обрыве Bluetooth. Команду «Добавь десять секунд» можно проверить во вкладке «Голос» при закрытом Skydive. Таймер и статистика остаются без изменений.

## 2.0 beta 4

- Guard can quit Skydive after ten seconds of continuous idle input after work. A visible draft, monitoring interruption or renewed activity cancels the countdown. The Auto-quit tab has an opt-out.
- Guard распознаёт возврат к пустому полю ввода после работы. Через 10 секунд ожидания он запрашивает выход. Новый ввод, продолжение работы или потеря статуса отменяют отсчёт. На вкладке «Автовыход» можно отключить это поведение.

## 2.0 beta 3

- Guard waits for listening or an active task before starting the three-minute default timer. You can start it manually if status detection is unavailable. Idle windows stay out of the statistics. The language switch now shows flags. Upgrading from 1.0 carries over the log when no version 2 data exists.
- Таймер ждёт начала работы или голосового ввода. Время до подключения не попадает в журнал. Для текстовых задач без доступа к статусам предусмотрена кнопка «Начать отсчёт».
- Лимит по умолчанию увеличен до трёх минут. В переключателе языка появились флаги 🇷🇺 и 🇺🇸. При обновлении с 1.0 сохраняется журнал, если ещё нет данных версии 2.

## 2.0 beta 2

- RU / EN switches the interface, dictation, spoken responses and the suggested rule for Skydive. Guard remembers the language choice. The disk image includes both setup guides and About files. Use the Instagram link in the app to send feedback.
- Stats shows daily usage by week, month or custom range. Session details clear weekly or monthly. Daily totals stay for 13 months including the current one.
- Интерфейс, распознавание речи, голосовые ответы и правило Skydive переключаются между русским и английским США. Выбор языка сохраняется.
- Добавлены график, выбор периода и автоматическая очистка журнала по понедельникам или первым числам месяца. Дневные суммы сохраняются за текущий и 12 предыдущих месяцев.
- В образе диска и в меню «Ещё» доступны полная инструкция и описание на двух языках. В окне программы появилась ссылка для отзывов в Instagram.
- Добавлены проверки голосовых команд на двух языках и расчётов статистики при переходе на летнее и зимнее время.

## 2.0 beta 1

- Guard now combines the timer and quit command. A separate Guard Key app is no longer needed.
- Initial setup offers session length and launch at login. This first beta used a one-minute default.
- Auto-quit shows a rule you can paste into Skydive’s custom instructions. Voice and status detection have separate switches.
- Guard pauses protection if an older version is active. This build requires Apple Silicon, macOS 26 or later and access to Skydive in ChatGPT.

- Таймер и команда завершения объединены в одном приложении. Отдельный Guard Key для этой версии не требуется.
- При первом запуске можно выбрать длительность и запуск при входе в систему. По умолчанию установлен лимит в одну минуту.
- «Автовыход» показывает готовое правило для Skydive. Вставка в пользовательские инструкции остаётся под контролем пользователя.
- Включение голоса и чтения статусов вынесено в отдельные настройки.
- При обнаружении прежних версий активный таймер приостанавливается, чтобы исключить одновременное управление одной задачей.
- Поддерживаются macOS 26 и новее на Mac с Apple Silicon. Программе нужен доступный пользователю Skydive в ChatGPT.
