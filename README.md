## Проектирование базы данных для предметной области "Мессенджер"

Выбранная предметная область - `"Мессенджер"`. 
Данная область включает `управление пользователями`, `чатами` (личными и групповыми), `участниками` чатов и `сообщениями`. 
Дизайн будет соблюдать принципы нормализации до НФБК, чтобы избежать аномалий вставки, обновления и удаления.

### Визуальная схема

![Схема](assets/1.png "Схема")

### Основные сущности предметной области

* Пользователи
* Чаты (личные и групповые)
* Участники чатов
* Сообщения
* Статусы прочтения сообщений
* Вложения
* Контакты (адресная книга)

**Основные сущности и атрибуты**:
  - **Users**: Хранит информацию о пользователях. Ключ: user_id.
  - **Chats**: Хранит чаты (тип: private/group). Ключ: chat_id.
  - **ChatMembers**: Связующая таблица для many-to-many между пользователями и чатами (с ролью, например, admin/member). Ключи: chat_id + user_id (композитный).
  - **Messages**: Хранит сообщения. Ключ: message_id. Зависит от chat_id и sender_id (user_id).

### Возможные расширения

* soft-delete сообщений
* реакции (emoji)
* pinned messages (закрепленные сообщения)
* last_seen пользователей (последняя активность)
* индексы под поиск сообщений

## DDL: создание таблиц

### 1. Пользователи

```sql
CREATE TABLE users (
    user_id     SERIAL PRIMARY KEY,
    username    VARCHAR(50) NOT NULL UNIQUE,
    email       VARCHAR(120) UNIQUE,
    phone       VARCHAR(30) UNIQUE,
    created_at  TIMESTAMP NOT NULL DEFAULT NOW()
);
```

---

### 2. Чаты

```sql
CREATE TABLE chats (
    chat_id     SERIAL PRIMARY KEY,
    chat_type   VARCHAR(20) NOT NULL CHECK (chat_type IN ('private', 'group')),
    created_at  TIMESTAMP NOT NULL DEFAULT NOW()
);
```

---

### 3. Участники чатов

(связь многие-ко-многим `users ↔ chats`)

```sql
CREATE TABLE chat_members (
    chat_id     INT NOT NULL REFERENCES chats(chat_id) ON DELETE CASCADE,
    user_id     INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    joined_at   TIMESTAMP NOT NULL DEFAULT NOW(),
    role        VARCHAR(20) NOT NULL CHECK (role IN ('member', 'admin')),

    PRIMARY KEY (chat_id, user_id)
);
```


---

### 4. Сообщения

```sql
CREATE TABLE messages (
    message_id  SERIAL PRIMARY KEY,
    chat_id     INT NOT NULL,
    sender_id   INT NOT NULL,
    content     TEXT NOT NULL,
    sent_at     TIMESTAMP NOT NULL DEFAULT NOW(),

    FOREIGN KEY (chat_id, sender_id)
        REFERENCES chat_members(chat_id, user_id)
        ON DELETE CASCADE
);
```

---

### 5. Статусы прочтения сообщений

(отделены от `messages` → соблюдение 3НФ)

```sql
CREATE TABLE message_reads (
    message_id  INT NOT NULL REFERENCES messages(message_id) ON DELETE CASCADE,
    user_id     INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    read_at     TIMESTAMP NOT NULL,

    PRIMARY KEY (message_id, user_id)
);
```

---

### 6. Вложения сообщений

```sql
CREATE TABLE message_attachments (
    attachment_id   SERIAL PRIMARY KEY,
    message_id      INT NOT NULL REFERENCES messages(message_id) ON DELETE CASCADE,
    file_url        TEXT NOT NULL,
    file_type       VARCHAR(30) NOT NULL,
    file_size       INT NOT NULL CHECK (file_size > 0)
);
```

---

### 7. Контакты пользователей

(адресная книга)

```sql
CREATE TABLE contacts (
    owner_id    INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    contact_id  INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    created_at  TIMESTAMP NOT NULL DEFAULT NOW(),

    PRIMARY KEY (owner_id, contact_id),
    CHECK (owner_id <> contact_id)
);
```

---

### Индексы для оптимизации
```sql
CREATE INDEX idx_messages_chat_id ON messages(chat_id);
CREATE INDEX idx_messages_sender_id ON messages(sender_id);
CREATE INDEX idx_chat_members_user_id ON chat_members(user_id);
```

## Нормализация
  - **1NF**: Все атрибуты атомарны, нет повторяющихся групп (нет массивов вложений в `messages`).
  - **2NF**: Нет частичных зависимостей от композитного ключа (в `chat_members` роль зависит от всего ключа).
  - **3NF**: Нет транзитивных зависимостей (`email` не зависит от `username`; все напрямую от `PK`).
  - **НФБК**: Каждый детерминант является кандидатом на ключ. Нет случаев, где non-key атрибут определяет часть ключа (Все функциональные зависимости идут от `user_id`, альтернативные ключи (`username`, `email`, `phone`) уникальны. Ключ `(chat_id, user_id)` однозначно определяет все остальные атрибуты.).

### Проверка нормальных форм

| Форма | Соблюдение                                |
| ----- | ----------------------------------------- |
| 1НФ   | атомарные значения                     |
| 2НФ   | нет частичных зависимостей             |
| 3НФ   | нет транзитивных зависимостей          |
| НФБК  | каждая детерминанта — кандидатный ключ |