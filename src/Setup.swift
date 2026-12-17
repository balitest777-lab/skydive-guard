import AppKit

enum Setup {
    static let defaultSeconds=180
    static let durations = [1, 2, 3, 5, 10, 15, 30, 60]
    static let width = 522.0
    static let height = 660.0
    static let rule = """
    «Добавь десять секунд» и другие просьбы продлить таймер относятся к Guard. Продолжай задачу.

    Перед отправкой или публикацией спроси подтверждение. Если нужен ответ, начни вопрос с «ЖДУ ОТВЕТА» и жди. Молчание не означает согласия.

    Проверь результат, сохрани его по просьбе и начни итог с «ГОТОВО». После двух неудачных попыток одного действия прекрати работу и начни объяснение с «ОСТАНОВЛЕНО».

    После проверки, если результат останется доступен после выхода, выполни последний шаг сам. Нажми один раз сочетание клавиш Control + Option + Command + 9. Это зарегистрированная команда Guard для завершения Skydive. Не ищи кнопку на экране и не закрывай другие приложения.
    """
    static let feedback = URL(string:"https://www.instagram.com/a.i_news_24/")!
    static let enRule = """
    “Add ten seconds” and other requests to extend the timer are for Guard. Continue the task.

    Ask before sending or publishing. If you need my reply, start your question with “WAITING FOR REPLY” and wait. Silence is never approval.

    Verify the result, save it if requested and start the final summary with “DONE”. After two failed attempts at the same action, stop and start a brief explanation with “STOPPED”.

    After verifying the result, if it will remain available after you exit, complete the final step yourself. Press Control + Option + Command + 9 once. This is the registered Guard shortcut to quit Skydive. Do not look for an on-screen button or close any other apps.
    """
    static func rule(_ language:Language)->String {language == .en ? enRule:rule}
    static func legacyRunning() -> Bool {
        #if SIMULATED
        return false
        #else
        return ["local.skydiveguard.unified","local.skydiveguard.key"].contains { id in
            NSRunningApplication.runningApplications(withBundleIdentifier:id).contains { !$0.isTerminated }
        }
        #endif
    }
}
