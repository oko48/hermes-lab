#!/bin/bash
# Яндекс-монитор объявлений Директа по Липецку (v3: проверка IP + все 34 запроса).
# Открывает реальный браузер (инкогнито) по списку запросов, делает 3 JPEG-кадра
# на каждый: верх / середина / низ выдачи. Регион — Липецк (lr=9).
# Первый запуск: macOS попросит «Запись экрана» и «Управление клавиатурой» — Разрешить.
# Запуск: bash ~/путь/до/yandex-ads-mac/yandex-ads.command
set -euo pipefail
trap 'echo ""; echo "⚠️ Сбой на строке $LINENO. Сфотографируй это окно и пришли мне — разберусь."; read -rp "Нажми Enter для выхода " _' ERR

caffeinate -dimsu & CAFF=$!   # не даём маку уснуть во время прогона
trap 'kill $CAFF 2>/dev/null || true' EXIT

# ==== список запросов (полный, 34 шт., как в мониторинге 29.11) ====
QUERIES=(
  "школа 21"
  "школа 21 липецк"
  "школа 21 сбер"
  "21 school"
  "школа 21 поступление"
  "школа 21 отзывы"
  "бассейн школа 21"
  "курсы IT Липецк"
  "курсы программирования Липецк"
  "IT школа Липецк"
  "компьютерные курсы Липецк"
  "курсы python Липецк"
  "курсы тестировщика Липецк"
  "курсы веб разработки Липецк"
  "курсы аналитика данных Липецк"
  "курсы 1С программиста Липецк"
  "обучение программированию для взрослых Липецк"
  "где выучиться на программиста Липецк"
  "IT работа Липецк обучение"
  "бесплатное обучение IT"
  "бесплатные курсы программирования"
  "бесплатное обучение программированию для взрослых"
  "IT обучение бесплатно от государства"
  "обучение IT содействие занятости"
  "переподготовка IT с нуля"
  "смена профессии IT"
  "как стать программистом с нуля"
  "войти в IT после 30"
  "обучение на программиста"
  "курсы искусственного интеллекта"
  "обучение нейросетям"
  "курсы кибербезопасности"
  "курсы devops"
  "курсы аналитика данных"
)
LR=9                       # код региона «Липецк» в Яндексе
SHOTS=3                    # кадров на запрос
LOAD_WAIT=9                # сек на загрузку тяжёлой выдачи
SCROLL_WAIT=3              # сек между кадрами

# ==== проверка IP: реклама в Директе подбирается по IP, не по lr ====
echo "Проверяю, откуда пойдёт трафик (10–20 сек)..."
GEO=""
for SVC in "https://ipwho.is/?lang=ru" "http://ip-api.com/json/?lang=ru"; do
  ONE=$(curl -fsS --max-time 10 "$SVC" 2>/dev/null | tr -d '\n' || true)
  [ -z "$ONE" ] && continue
  CITY=$(echo "$ONE" | grep -o '"city": *"[^"]*"' | head -1 | cut -d'"' -f4)
  COUNTRY=$(echo "$ONE" | grep -o '"country": *"[^"]*"' | head -1 | cut -d'"' -f4)
  [ -n "$CITY" ] && GEO="$CITY | $COUNTRY" && break
done
if [ -z "$GEO" ]; then
  echo "⚠️ Не удалось определить город по IP (нет сети или сервис недоступен)."
  echo "   Если включён VPN — реклама будет не липецкая. Продолжить? [y/N]"
  read -r A; [ "${A,,}" = "y" ] || exit 0
elif [[ "${GEO,,}" == *липецк* || "${GEO,,}" == *lipetsk* || "${GEO,,}" == *липецкой* ]]; then
  echo "✅ IP определён: $GEO — отлично, это Липецк."
else
  echo "⚠️ IP определён как: $GEO. Яндекс покажёт рекламу для этого региона,"
  echo "   а не для Липецка (скорее всего, включён VPN)."
  echo "   Выключи VPN и запусти скрипт заново. Всё равно продолжить? [y/N]"
  read -r A; [ "${A,,}" = "y" ] || exit 0
fi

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
