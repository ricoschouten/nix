export class Book {
  constructor(state) {
    this.sql = state.storage.sql;
    this.sql.exec(
      "CREATE TABLE IF NOT EXISTS entries (id INTEGER PRIMARY KEY, name TEXT NOT NULL, message TEXT NOT NULL, at TEXT NOT NULL DEFAULT (datetime('now')))",
    );
  }

  async fetch(request) {
    if (request.method === "POST") {
      const form = await request.formData();
      const name = String(form.get("name") ?? "").trim().slice(0, 60);
      const message = String(form.get("message") ?? "").trim().slice(0, 500);
      if (name && message) {
        this.sql.exec("INSERT INTO entries (name, message) VALUES (?, ?)", name, message);
      }
      return Response.redirect(new URL("/", request.url), 303);
    }
    if (new URL(request.url).pathname === "/entries.json") {
      return Response.json(this.entries());
    }
    return new Response(page(this.entries()), {
      headers: { "content-type": "text/html; charset=utf-8" },
    });
  }

  entries() {
    return this.sql
      .exec("SELECT name, message, at FROM entries ORDER BY id DESC LIMIT 100")
      .toArray();
  }
}

const escape = (text) =>
  String(text).replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

const page = (entries) => `<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Guestbook on celld</title>
<style>
  body { font: 16px/1.5 system-ui, sans-serif; max-width: 40rem; margin: 3rem auto; padding: 0 1rem; }
  form { display: grid; gap: .5rem; margin-bottom: 2rem; }
  input, textarea, button { font: inherit; padding: .5rem; }
  li { margin-bottom: 1rem; list-style: none; }
  ul { padding: 0; }
  small { color: #666; }
</style>
<h1>Guestbook</h1>
<p>A Worker and a SQLite Durable Object, served by celld.</p>
<form method="post">
  <input name="name" placeholder="Name" required maxlength="60">
  <textarea name="message" placeholder="Message" required maxlength="500"></textarea>
  <button>Sign</button>
</form>
<ul>
${entries
  .map(
    (e) =>
      `<li><strong>${escape(e.name)}</strong> <small>${escape(e.at)} UTC</small><br>${escape(e.message)}</li>`,
  )
  .join("\n")}
</ul>
</html>`;

export default {
  fetch(request, env) {
    return env.BOOK.getByName("main").fetch(request);
  },
};
