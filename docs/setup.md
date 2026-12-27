# Setup

These instructions assume you have a running n8n instance, a Gmail account for testing and a PostgreSQL server that n8n can reach.

## 1. Prepare PostgreSQL

Create the database `inbox_automation` first. Run [schema.sql](../database/schema.sql) against that database:

```bash
createdb -U YOUR_DB_USER inbox_automation
psql -U YOUR_DB_USER -d inbox_automation -f database/schema.sql
```

Run these commands from the repository root with an authorised database user. If PostgreSQL runs in Docker, use a client that can connect to it. Give the n8n database role permission to connect to the database, use the public schema and select, insert and update rows in `email_processing`.

## 2. Prepare persistent file storage

The workflow writes attachments to these directories inside the n8n container:

| Category | Container directory |
| --- | --- |
| Invoice | `/home/node/.n8n-files/p02/invoices/` |
| Order | `/home/node/.n8n-files/p02/orders/` |
| Other | `/home/node/.n8n-files/p02/other/` |

On the Docker host, create the directories:

```bash
mkdir -p n8n-files/p02/{invoices,orders,other}
```

Add this bind mount to the existing n8n service in Docker Compose. Adjust the host path for your Compose file and keep the existing n8n data volume.

```yaml
volumes:
  - ./n8n-files/p02:/home/node/.n8n-files/p02:rw
```

Check the container user with `docker compose exec n8n id`. For UID and GID 1000, for example:

```bash
sudo chown -R 1000:1000 n8n-files/p02
chmod 750 n8n-files/p02 n8n-files/p02/{invoices,orders,other}
```

Use the actual UID and GID for your deployment. If n8n restricts file access, ensure the mounted directory is allowed. Recreate the n8n container after changing its Compose configuration. If you use another container path, update it in **Prepare Attachments**.

## 3. Import the workflow

Import [inbox-attachment-workflow.json](../workflows/inbox-attachment-workflow.json) from the n8n workflow menu and save it. Leave it inactive while configuring the nodes.

## 4. Configure credentials and labels

**PostgreSQL:** Create a PostgreSQL credential in n8n with the database host (the Docker service name if both services share a network), port, database `inbox_automation`, username and password. Configure SSL as required. Select the credential in **Register Email**, **Record Invalid Email** and **Record Processed Email**.

**Gmail:** Create a Gmail OAuth 2.0 credential in n8n. For a self-hosted instance using custom OAuth credentials, create a Google Cloud project, enable the Gmail API, configure the OAuth consent screen and create a web application OAuth client. Add the exact OAuth redirect URL shown by n8n to the client's authorised redirect URIs. If the OAuth app is in testing mode, add the Gmail account as a test user. Enter the client ID and secret in n8n, then connect the test Gmail account. The account must grant permissions to read messages, download attachments and modify labels.

Select the connected credential in **Gmail Trigger**, **Label Processed Email** and **Label Invalid Email**. In Gmail, create two labels:

- Processed (green in the original setup)
- Needs Review (orange in the original setup)

Select **Processed** in **Label Processed Email** and **Needs Review** in **Label Invalid Email**. The colours are optional. Label IDs vary by mailbox and are not included in the export.

## 5. Optional error notifications

If you have a reusable error workflow, open the main workflow's settings and select it as the Error Workflow. A typical error workflow starts with an Error Trigger and sends a Telegram message through a configured bot credential and chat ID. Create or import your own error workflow; it is not included here.

The original deployment used a separate Global Error Handler. Automatic execution failures invoke the registered handler; manual test executions do not invoke it automatically.

## 6. Run the workflow

Use a test mailbox and database. Publish or activate the workflow to enable the Gmail Trigger, which polls every minute. Send the test emails described in [testing.md](testing.md). Inspect n8n executions, database rows, saved files and Gmail labels.

For technical failures, inspect the execution, database record and any partial files before deliberately replaying a message. Replaying a registered message alone is not sufficient because the duplicate check skips it. See [limitations](architecture.md#known-limitations).

Keep credentials, real emails, logs, database dumps and stored attachments outside the public repository.
