# Inbox & Attachment Automation

An n8n automation that classifies incoming Gmail messages, validates attachments, stores files by category and tracks processing outcomes in PostgreSQL. It helps reduce manual inbox sorting and keeps a record of processed and invalid messages.

![Inbox & Attachment Automation workflow in n8n](assets/inbox-attachment-workflow.webp)

## How it works

1. Poll Gmail every minute and normalize incoming email data and attachments.
2. Register each message in PostgreSQL and skip previously registered Gmail message IDs.
3. Classify emails as invoices, orders or other messages using English and German keywords.
4. Validate required email information and attachment types. Save valid attachments in category-specific directories.
5. Update the database and apply either the **Processed** or **Needs Review** Gmail label.

Classification is rule-based and does not use an AI model. Technical failures can trigger Telegram notifications through a separately configured error workflow.

## Technologies

n8n, JavaScript, PostgreSQL 16, SQL, Gmail API, OAuth 2.0, Docker and Telegram Bot API (optional error notifications).

The workflow was developed and tested on Ubuntu Server.

## Getting started

1. Set up n8n and create the PostgreSQL database `inbox_automation`. Run [schema.sql](database/schema.sql) to create the `email_processing` table in that database.
2. Prepare persistent, writable attachment directories.
3. Import the [workflow](workflows/inbox-attachment-workflow.json) and configure Gmail OAuth 2.0 and PostgreSQL credentials.
4. Create the required Gmail labels and select them in the labeling nodes.
5. Optionally connect an error workflow, then enable automatic execution in a test mailbox.

Follow the [setup instructions](docs/setup.md) for paths, permissions and credential configuration. The supplied workflow is inactive and contains no credential bindings or instance-specific label IDs.

## Example input and output

The [sample invoice](examples/sample-invoice.pdf) and [sample order](examples/sample-order.csv) contain synthetic data for testing. Send them as attachments to test messages with subjects containing `invoice` or `order` respectively.

The final automatic test produced these database results:

| Subject | Category | Status | Attachments | Error reason |
| --- | --- | --- | --- | --- |
| Invoice INV-2026-008 | invoice | processed | 1 | — |
| Invoice INV-2026-009 | invoice | invalid | 0 | Missing required attachment |
| Weekly team meeting | other | processed | 0 | — |

The database also stores the message ID, sender, timestamps and saved file paths. Duplicate prevention is based on the Gmail message ID, not attachment contents.

## Documentation

- [Setup and configuration](docs/setup.md)
- [Workflow architecture and limitations](docs/architecture.md)
- [Testing and verification](docs/testing.md)

## Licence

Released under the [MIT Licence](LICENSE).
