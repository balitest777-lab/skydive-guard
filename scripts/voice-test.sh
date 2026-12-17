#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/voice
en=('Add ten seconds' 'Work for five minutes' 'How much time is left?' 'Timer, resume' 'Timer, end session' 'Add twenty seconds' 'Do not add ten seconds')
ru=('Добавь десять секунд' 'Работай пять минут' 'Сколько осталось времени?' 'Таймер, продолжаем' 'Таймер, заверши сеанс' 'Добавь двадцать секунд' 'Не добавляй десять секунд')
for i in 0 1 2 3 4 5 6; do
    /usr/bin/say -v Samantha -o "build/voice/en$i.aiff" "${en[$i]}"
    /usr/bin/say -v Milena -o "build/voice/ru$i.aiff" "${ru[$i]}"
done
/usr/bin/swiftc -swift-version 5 src/{Core,Language,Usage,Speech}.swift test/Audio.swift -o build/TestAudio
build/TestAudio
