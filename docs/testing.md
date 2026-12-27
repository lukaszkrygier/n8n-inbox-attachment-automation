# Testing

The following scenarios were successfully checked on a self-hosted n8n instance on December 27, 2026. These are observed manual and end-to-end checks, not automated unit tests.

| Scenario | What was checked |
| --- | --- |
| Gmail OAuth authentication | The Gmail account was connected. |
| Email retrieval | Incoming messages were retrieved. |
| Metadata normalization | Message and attachment metadata were mapped. |
| Duplicate prevention | Registered message IDs were skipped. |
| Invoice classification | Invoice messages were classified as invoice. |
| Order classification | Order messages were classified as order. |
| General email classification | Unmatched messages were classified as other. |
| PDF attachment storage | PDF files were saved. |
| CSV attachment storage | CSV files were saved. |
| Multiple attachments | More than one file from a message was processed. |
| Missing required attachment | A missing invoice or order attachment was detected. |
| Unsupported invoice attachment | A disallowed invoice attachment was rejected. |
| General email without attachments | General messages could be processed without files. |
| PostgreSQL status updates | Processing outcomes were recorded. |
| Gmail status labeling | Corresponding labels were applied. |
| Telegram technical error notifications | A failed automatic run triggered a notification. |
| Automatic execution | Processing ran without manual intervention. |
| Multiple emails in one poll | More than one email was handled in a polling execution. |
| Mixed valid and invalid emails | Both branches handled their respective messages in one execution. |

## Final automatic test

| Subject | Category | Status | Attachment count | Error reason |
| --- | --- | --- | --- | --- |
| Invoice INV-2026-008 | invoice | processed | 1 | — |
| Invoice INV-2026-009 | invoice | invalid | 0 | Missing required attachment |
| Weekly team meeting | other | processed | 0 | — |

File persistence was also checked directly on the Ubuntu server. For the Telegram check, a temporary Stop And Error node was added, an automatic Gmail-triggered run was allowed to fail and the notification was verified. The temporary node was removed afterwards.

## Repeat the checks

Use a test mailbox, database and storage directories. Send these messages using the synthetic sample files:

| Subject | Attachment | Expected status |
| --- | --- | --- |
| Sample invoice | [sample-invoice.pdf](../examples/sample-invoice.pdf) | processed |
| Sample order | [sample-order.csv](../examples/sample-order.csv) | processed |
| Invoice without attachment | None | invalid |
| Invoice with CSV | [sample-order.csv](../examples/sample-order.csv) | invalid |
| Weekly team meeting | None | processed |

Include non-empty message content. After an automatic execution, check the Gmail labels, the attachment directories and the following database query:

```sql
SELECT subject, category, status, attachment_count, error_reason, saved_files
FROM email_processing
ORDER BY created_at DESC;
```

To check duplicate prevention, replay the same Gmail message ID in a controlled test; sending a new email with the same subject creates a different ID. Verify that only one row exists for the original ID. To check notifications, use an isolated test configuration with your own error workflow and restore it afterwards.

The synthetic examples are for reproducible checks and were not used to produce the recorded test results above. The exported workflow has not yet been imported and tested in a separate clean n8n instance.
