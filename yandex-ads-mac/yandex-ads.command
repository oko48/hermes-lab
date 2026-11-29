#!/bin/bash
# Яндекс-монитор объявлений Директа по Липецку (v2, после code-review Claude Code).
# Открывает реальный браузер (инкогнито) по списку запросов, делает 3 JPEG-кадра
# на каждый: верх / середина / низ выдачи. Регион — Липецк (lr=9).
# Первый запуск: macOS попросит «Запись экрана» и «Управление клавиатурой» — Разрешить.
# Запуск: bash ~/путь/до/yandex-ads-mac/yandex-ads.command
set -euo pipefail
trap 'echo ""; echo "⚠️ Сбой на строке $LINENO. Сфотографируй это окно и пришли мне — разберусь."; read -rp "Нажми Enter для выхода " _' ERR

caffeinate -dimsu & CAFF=$!   # не даём маку уснуть во время прогона
trap 'kill $CAFF 2>/dev/null || true' EXIT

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
LR=9                       # код региона «Липецк» в Яндексе
SHOTS=3                    # кадров на запрос
LOAD_WAIT=9                # сек на загрузку тяжёлой выдачи
SCROLL_WAIT=3              # сек между кадрами

TS=$(date +%Y-%m-%d_%H-%M)
OUT="$HOME/YandexAds/$TS"
mkdir -p "$OUT"

if open -Ra "Google Chrome" 2>/dev/null; then BR="Google Chrome"
elif open -Ra Safari 2>/dev/null; then BR="Safari"
else echo "Не нашёл ни Chrome, ни Safari"; exit 1; fi

echo "Браузер: $BR | регион: Липецк (lr=$LR)"
echo "Скрины пойдут в: $OUT"
echo ""
echo "ВАЖНО перед стартом:"
echo "  • если Chrome открывается впервые — открой его заранее и закрой"
echo "    приветственные окна («сделать браузером по умолчанию», «войти»);"
echo "  • при первом запросе может встать баннер cookie — скрипт сам нажмёт Enter,"
echo "    в этот момент ничего не трогай;"
echo "  • если macOS спросит разрешения (Запись экрана / Аксессуары /"
echo "    Управление Chrome) — нажми «Открыть настройки», поставь галочку"
echo "    Терминалу, и запусти скрипт заново."
sleep 4

i=0
for Q in "${QUERIES[@]}"; do
  i=$((i+1))
  NUM=$(printf "%02d" "$i")
  ENC="${Q// /+}"          # пробелы в «+», остальное браузер закодирует сам
  URL="https://yandex.ru/search/?text=${ENC}&lr=${LR}"

  if [ "$BR" = "Google Chrome" ]; then
    open -na "Google Chrome" --args --incognito "$URL"
  else
    echo "  (Safari: приватность не гарантируется — лучше запустить в Chrome)"
    open -na Safari --args "$URL" 2>/dev/null || open "$URL"
  fi
  sleep 2
  osascript -e "tell application \"$BR\" to activate" 2>/dev/null || true

  # прячем Терминал (F11/mission-control hide? нет) — минимизируем окно Терминала
  osascript -e 'tell application "System Events" to tell process "Terminal"
    try
      set miniaturized of front window to true
    end try
  end tell' 2>/dev/null || true
  sleep 2

  if [ "$i" -eq 1 ]; then
    # единственный «слепой» Enter — снять cookie-баннер
    osascript -e 'tell application "System Events" to keystroke return' 2>/dev/null || true
    sleep 2
  fi

  for j in $(seq 1 "$SHOTS"); do
    screencapture -x -o -t jpg "$OUT/${NUM}-q${j}.jpg"
    osascript -e 'tell application "System Events" to key code 121' 2>/dev/null || true  # PageDown
    sleep "$SCROLL_WAIT"
  done
  echo "  [$NUM/${#QUERIES[@]}] «$Q» — ок"

  osascript -e "tell application \"$BR\" to close front window" 2>/dev/null || true
  sleep $((5 + RANDOM % 6))   # случайная пауза — меньше шансов на капчу
done

cd "$HOME/YandexAds"
zip -qr "ads-$TS.zip" "$(basename "$OUT")" || ditto -c -k --sequesterRsrc "$(basename "$OUT")" "ads-$TS.zip"
open "$OUT"

echo ""
echo "✅ Готово. Скрины: $OUT"
echo "Архив: $HOME/YandexAds/ads-$TS.zip"
echo "Пришли zip (или все jpg) мне в Telegram — соберу матрицу объявлений."
echo "Повтори прогон вечером: объявления ротируются в течение дня."
