#!/bin/bash
CSV_FILE="/root/Users.csv"

# Пропускаем заголовок, читаем построчно с разделителем ;
tail -n +2 "$CSV_FILE" | while IFS=';' read -r firstName lastName role phone ou street zip city country password; do
    # Формируем логин: первая буква имени + фамилия (в нижнем регистре)
    username="${firstName:0:1}${lastName}"
    username="${username,,}"

    # Создаём OU, если её нет
    if [ -n "$ou" ] && ! samba-tool ou list | grep -q "OU=$ou"; then
        samba-tool ou create "OU=$ou" 2>/dev/null
    fi

    # Создаём пользователя с атрибутами
    samba-tool user create "$username" "$password" \
        --given-name="$firstName" \
        --surname="$lastName" \
        --job-title="$role" \
        --telephone-number="$phone" \
        --userou="OU=$ou" 2>/dev/null

    echo "Создан: $username"
done