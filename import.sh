#!/bin/bash
CSV_FILE="/root/Users.csv"

# Убираем возможные CR (\r) из файла, чтобы пароль не ломался
sed -i 's/\r$//' "$CSV_FILE"

tail -n +2 "$CSV_FILE" | while IFS=';' read -r firstName lastName role phone ou street zip city country password; do
    # Очистка логина от пробелов и недопустимых символов
    raw="${firstName:0:1}${lastName}"
    username=$(echo "$raw" | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9._-')

    # Если логин пустой — пропускаем
    if [ -z "$username" ]; then
        echo "SKIP: пустой логин для $firstName $lastName"
        continue
    fi

    # Создаём OU (если ещё нет)
    if [ -n "$ou" ] && ! samba-tool ou list 2>/dev/null | grep -qi "OU=${ou},"; then
        samba-tool ou create "OU=$ou" 2>/dev/null
    fi

    # Если пользователь уже есть — только сбрасываем пароль из CSV
    if samba-tool user list | grep -qi "^${username}$"; then
        echo "EXISTS: $username — сбрасываю пароль из CSV"
        samba-tool user setpassword "$username" --newpassword="$password" 2>&1 | tee -a /root/import.log
        continue
    fi

    # Создаём пользователя (пароль передаём, но ниже всё равно переустановим)
    samba-tool user create "$username" "$password" \
        --given-name="$firstName" \
        --surname="$lastName" \
        --job-title="$role" \
        --telephone-number="$phone" \
        --userou="OU=$ou" \
        2>&1 | tee -a /root/import.log

    # Явно устанавливаем пароль из CSV (гарантия совпадения)
    samba-tool user setpassword "$username" --newpassword="$password" 2>&1 | tee -a /root/import.log

    # Разблокируем, если вдруг заблокирован
    samba-tool user enable "$username" 2>/dev/null

    echo "Created: $username (пароль установлен из CSV)"
done
