# Workflow architecture

The workflow contains 15 functional nodes and five visual sections. The [workflow screenshot](../README.md) shows the processing paths.

## Email ingestion and normalization

**Gmail Trigger** polls every minute and downloads attachments. **Normalize Email** extracts the Gmail message ID, first sender address, subject, plain-text body and sent date. It counts attachments and creates metadata with binary keys, filenames, extensions and MIME types while preserving binary data.

## Duplicate prevention

**Register Email** inserts the message into PostgreSQL with an initial status of `processing`. The table uses the Gmail message ID as its primary key. The parameterized SQL query uses `ON CONFLICT DO NOTHING` and returns a Boolean `is_new`. Only newly registered messages continue through **Is New Email?**.

## Classification and validation

**Classify Email** restores the normalized data and uses case-insensitive, whole-word keyword rules. The subject takes priority over the body. Within either text, invoice keywords take priority over order keywords.

| Category | Keywords |
| --- | --- |
| `invoice` | invoice, invoices, rechnung, rechnungen |
| `order` | order, orders, bestellung, bestellungen |
| `other` | No matching keywords |

**Validate Email & Attachments** checks that the sender is present and the subject or body contains information.

| Category | Attachment required | Allowed extensions |
| --- | --- | --- |
| invoice | Yes | PDF |
| order | Yes | PDF, CSV, XLSX |
| other | No | PDF, CSV, XLSX |

Attachments must have a filename and a corresponding binary entry. Extensions and declared MIME types must match the allowed pairs: PDF (`application/pdf`), CSV (`text/csv` or `application/csv`) and XLSX (`application/vnd.openxmlformats-officedocument.spreadsheetml.sheet`). Validation errors are combined into an error reason. Invalid messages take a separate branch without writing attachment files.

## Attachment processing

**Has Attachments?** routes valid emails with files to **Prepare Attachments**. The code creates one item per attachment and checks the category and message ID. It removes the original filename extension, replaces unsafe characters with underscores and limits the base name to 100 characters.

The resulting filename follows `<message_id>_<zero-based index>_<sanitized name>.<extension>`. **Save Attachments** writes each file to the category directory configured in [setup.md](setup.md). **Group Saved Attachments** collects the saved paths by message ID. Valid messages without attachments bypass these nodes.

## Status tracking and Gmail labeling

The `email_processing` table is defined in [schema.sql](../database/schema.sql). It stores message metadata, category, attachment count, status, error reason, timestamps and a JSONB array of saved file paths. All three SQL queries use positional parameters.

| Status | Meaning |
| --- | --- |
| `processing` | Message registered; processing has not completed. |
| `processed` | Valid message recorded, with saved paths (or an empty array). |
| `invalid` | Validation failed and the reason was recorded. |
| `failed` | Allowed by the database schema but not set by the current workflow. |

**Record Processed Email** updates the database before **Label Processed Email** applies the Processed label. The invalid branch updates the database and then applies Needs Review.

## Error handling and limitations

Invalid email data is a handled outcome, not a technical failure. Unexpected execution errors stop the workflow. In the tested deployment, a separate Global Error Handler sends Telegram notifications for failed automatic executions. It is not part of this repository.

### Known limitations

- Classification is keyword-based, not AI-based. Ambiguous messages may be misclassified.
- Validation checks extensions, declared MIME types and binary entries. It does not inspect document contents, scan for malware or verify sender authenticity.
- OCR, invoice data extraction and financial validation are outside the scope.
- Duplicate prevention uses Gmail message IDs, not document contents.
- Technical failures after registration can leave messages in `processing`. Automatic retries, failed-status updates and interrupted-message recovery are not implemented.
- File writes, database updates and Gmail labeling are separate operations and are not atomic.
- Recovery requires inspecting the failed execution, database record and partially saved files before deliberately replaying the affected message.
- File paths, credentials, labels and any error workflow must be configured for the target installation.
- The sanitized export was structurally checked but has not been imported and tested in a separate clean n8n instance.

Potential future improvements include explicit failed-status tracking and controlled retry and recovery. These are not implemented.
