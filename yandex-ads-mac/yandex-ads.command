#!/bin/bash
# Яндекс-монитор: объявления Директа по Липецку.
# Открывает реальный браузер по очереди на каждый запрос и делает 3 скриншота
# (верх / середина / низ страницы). Режим инкогнито, чтобы персонализация
# не портила картину. Первый запуск macOS спросит разрешения — жмём Разрешить.
# Использование: bash ~/yandex-ads.command   (или двойной клик по .command)
set -euo pipefail

# ==== список запросов (правь под себя) ====
QUERIES=(
  "курсы IT Липецк"
  "школа 21 липецк"
  "школа 21"
  "курсы программирования Липецк"
  "бесплатное обучение IT"
  "переподготовка IT с нуля"
  "где выучиться на программиста Липецк"
  "смена профессии IT"
  "курсы тестировщика Липецк"
  "IT работа Липецк обучение"
)

SHOTS_PER_QUERY=3      # верх, середина, низ
LOAD_WAIT=8            # секунд на загрузку страницы
SCROLL_WAIT=3          # секунд между кадрами

OUT="$HOME/YandexAds/$(date +%Y-%m-%d_%H-%M)"
mkdir -p "$OUT"

# браузер: Chrome предпочтительно, иначе Safari
if [ -d "/Applications/Google Chrome.app" ]; then
  BR="Google Chrome"
elif [ -d "/Applications/Safari.app" ]; then
  BR="Safari"
else
  echo "Не нашёл ни Chrome, ни Safari."; exit 1
fi

echo "Браузер: $BR"
echo "Папка со скринами: $OUT"
echo "Первый запрос откроется через 3 секунды. Если выскочит баннер cookies —"
echo "один раз нажми «Принять»/«Allow», дальше скрипт сам."
sleep 3

i=0
for Q in "${QUERIES[@]}"; do
  i=$((i+1))
  NUM=$(printf "%02d" "$i")
  ENC=$(python3 - "$Q" <<'PY'
import sys, urllib.parse
print(urllib.parse.quote(sys.argv[1]))
PY
)
  URL="https://yandex.ru/search/?text=${ENC}&lr=2122"   # lr=2122 — регион Липецк

  # приватное окно Chrome (инкогнито); Safari — приватное окно через меню
  if [ "$BR" = "Google Chrome" ]; then
    open -na "Google Chrome" --args --incognito "$URL"
  else
    osascript <<OSA
tell application "Safari"
  activate
  make new document with properties {URL:"$URL"}
end tell
tell application "System Events" to tell process "Safari"
  try
    click menu item "Новое приватное окно" of menu "Файл" of menu bar 1
    delay 1
    set value of text field 1 of sheet 1 of window 1 to "$URL"
    key code 36
  end try
end tell
OSA
  fi

  sleep "$LOAD_WAIT"
  osascript -e 'tell application "System Events" to keystroke return' 2>/dev/null || true
  sleep 1

  for j in $(seq 1 "$SHOTS_PER_QUERY"); do
    screencapture -x -o "$OUT/${NUM}-q${j}.png"
    # прокрутка вниз на экран
    osascript -e 'tell application "System Events" to key code 121' 2>/dev/null || true
    sleep "$SCROLL_WAIT"
  done
  echo "  [$NUM] «$Q» — снято $SHOTS_PER_QUERY кадров"

  # закрыть окно, чтобы не копить десятки
  osascript <<OSA
tell application "$BR" to close front window
OSA
  sleep 1
done

cd "$HOME/YandexAds"
zip -qr "ads-$(date +%Y-%m-%d_%H-%M).zip" "$(basename "$OUT")"
ZIPFILE="$HOME/YandexAds/ads-$(date +%Y-%m-%d_%H-%M).zip"
open "$OUT"

echo ""
echo "Готово. Скрины: $OUT"
echo "Архив для отправки: $ZIPFILE"
echo "Пришли этот zip мне в Telegram — разберу каждое объявление в матрицу."
echo "Совет: прогони скрипт ещё раз вечером (объявления ротируются в течение дня)."
