CREATE TABLE IF NOT EXISTS email_processing (
    message_id TEXT PRIMARY KEY,
    sender_email TEXT,
    subject TEXT,
    sent_at TIMESTAMPTZ,
    category TEXT,
    attachment_count INTEGER NOT NULL DEFAULT 0,
    status TEXT NOT NULL DEFAULT 'processing',
    error_reason TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    processed_at TIMESTAMPTZ,
    saved_files JSONB NOT NULL DEFAULT '[]'::jsonb,

    CHECK (attachment_count >= 0),
    CHECK (status IN ('processing', 'processed', 'invalid', 'failed')),
    CHECK (category IN ('invoice', 'order', 'other'))
);
