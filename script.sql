-- Пользователи
CREATE TABLE users (
    user_id     SERIAL PRIMARY KEY,
    username    VARCHAR(50) NOT NULL UNIQUE,
    email       VARCHAR(120) UNIQUE,
    phone       VARCHAR(30) UNIQUE,
    created_at  TIMESTAMP NOT NULL DEFAULT NOW()
);

-- Чаты
CREATE TABLE chats (
    chat_id     SERIAL PRIMARY KEY,
    chat_type   VARCHAR(20) NOT NULL CHECK (chat_type IN ('private', 'group')),
    created_at  TIMESTAMP NOT NULL DEFAULT NOW()
);

-- Участники чатов
CREATE TABLE chat_members (
    chat_id     INT NOT NULL REFERENCES chats(chat_id) ON DELETE CASCADE,
    user_id     INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    joined_at   TIMESTAMP NOT NULL DEFAULT NOW(),
    role        VARCHAR(20) NOT NULL CHECK (role IN ('member', 'admin')),

    PRIMARY KEY (chat_id, user_id)
);

-- Сообщения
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

-- Статусы прочтения сообщений
CREATE TABLE message_reads (
    message_id  INT NOT NULL REFERENCES messages(message_id) ON DELETE CASCADE,
    user_id     INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    read_at     TIMESTAMP NOT NULL,

    PRIMARY KEY (message_id, user_id)
);

-- Вложения сообщений
CREATE TABLE message_attachments (
    attachment_id   SERIAL PRIMARY KEY,
    message_id      INT NOT NULL REFERENCES messages(message_id) ON DELETE CASCADE,
    file_url        TEXT NOT NULL,
    file_type       VARCHAR(30) NOT NULL,
    file_size       INT NOT NULL CHECK (file_size > 0)
);

-- Контакты пользователей
CREATE TABLE contacts (
    owner_id    INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    contact_id  INT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    created_at  TIMESTAMP NOT NULL DEFAULT NOW(),

    PRIMARY KEY (owner_id, contact_id),
    CHECK (owner_id <> contact_id)
);

-- Индексы для оптимизации
CREATE INDEX idx_messages_chat_id ON messages(chat_id);
CREATE INDEX idx_messages_sender_id ON messages(sender_id);
CREATE INDEX idx_chat_members_user_id ON chat_members(user_id);