"""Local desktop dashboard. Only trusted project code is executed."""
import json
from pathlib import Path
import queue
import threading
import tkinter as tk
from tkinter import ttk, filedialog, messagebox

import runner


class App:
    def __init__(self, root):
        self.root = root
        self.report = None
        self.running = False
        self.events = queue.Queue()
        self.rows = {}
        root.title("Pocket Archivist | Test Bench")
        root.geometry("1000x700")
        root.minsize(780, 560)
        root.configure(bg="#1e2028")
        style = ttk.Style(root)
        style.theme_use("clam")
        style.configure(".", font=("Segoe UI", 10), background="#252832", foreground="#eeedf3")
        style.configure("TButton", padding=8, background="#3b354c")
        style.map("TButton", background=[("active", "#59466e")])
        style.configure("TNotebook.Tab", padding=(14, 8))
        style.configure("Treeview", rowheight=29, background="#20222b",
                        fieldbackground="#20222b", foreground="#eeedf3")
        style.configure("Treeview.Heading", background="#343642")
        style.map("Treeview", background=[("selected", "#59466e")])
        shell = tk.Frame(root, bg="#1e2028", padx=20, pady=16)
        shell.pack(fill="both", expand=True)
        tk.Label(shell, text="Pocket Archivist", font=("Segoe UI", 23, "bold"),
                 bg="#1e2028", fg="#d3b0fc").pack(anchor="w")
        version, _ = runner.identity()
        self.status = tk.StringVar(value=f"Test Bench {runner.VERSION}  |  Addon v{version}  |  Not yet tested")
        tk.Label(shell, textvariable=self.status, bg="#1e2028", fg="#c4c6d0",
                 font=("Segoe UI", 11), wraplength=850, justify="left").pack(anchor="w", pady=(4, 12))
        controls = ttk.Frame(shell)
        controls.pack(fill="x", pady=(0, 12))
        self.run_button = ttk.Button(controls, text="Run all checks", command=self.start)
        self.run_button.pack(side="left")
        self.candidate_button = ttk.Button(controls, text="Check release ZIP…", command=self.choose_zip)
        self.candidate_button.pack(side="left", padx=(8, 0))
        self.export_button = ttk.Button(controls, text="Export report", command=self.export, state="disabled")
        self.export_button.pack(side="left", padx=8)
        self.progress = ttk.Progressbar(controls, mode="indeterminate")
        self.progress.pack(side="right", fill="x", expand=True, padx=(20, 0))
        notebook = ttk.Notebook(shell)
        notebook.pack(fill="both", expand=True)
        automated = ttk.Frame(notebook, padding=8)
        manual = ttk.Frame(notebook, padding=12)
        notebook.add(automated, text="Automated checks")
        notebook.add(manual, text="In-game checks")
        ttk.Label(automated, text="Real addon Lua; simulated APIs and data fixtures. No game client.").pack(anchor="w", pady=(0, 8))
        table_frame = ttk.Frame(automated)
        table_frame.pack(fill="both", expand=True)
        self.table = ttk.Treeview(table_frame, columns=("status", "check", "time"), show="headings", height=11)
        for key, title, width in (("status", "Result", 90), ("check", "Check", 520), ("time", "Seconds", 90)):
            self.table.heading(key, text=title)
            self.table.column(key, width=width, stretch=key=="check")
        self.table.pack(side="left", fill="both", expand=True)
        scrollbar = ttk.Scrollbar(table_frame, orient="vertical", command=self.table.yview)
        scrollbar.pack(side="right", fill="y")
        self.table.configure(yscrollcommand=scrollbar.set)
        for tag, color in (("PASS", "#a7d9b4"), ("FAIL", "#ffa5a5"),
                           ("BLOCKED", "#ffc87b"), ("SKIP", "#e8cf87")):
            self.table.tag_configure(tag, foreground=color)
        self.table.bind("<<TreeviewSelect>>", self.detail)
        ttk.Label(automated, text="Selected check output").pack(anchor="w", pady=(12, 4))
        log_frame = ttk.Frame(automated)
        log_frame.pack(fill="both", expand=True)
        self.log = tk.Text(log_frame, wrap="word", height=8, bg="#181a21", fg="#e2e0e9",
                           font=("Consolas", 10), relief="flat", padx=10, pady=8, state="disabled")
        self.log.pack(side="left", fill="both", expand=True)
        scroll = ttk.Scrollbar(log_frame, command=self.log.yview)
        scroll.pack(side="right", fill="y")
        self.log.configure(yscrollcommand=scroll.set)
        self.set_log("Run all checks, then select any result to inspect its output.")
        ttk.Label(manual, text="Record what you or another tester actually verified in WoW Forever.",
                  wraplength=700).pack(anchor="w", pady=(0, 10))
        self.manual = []
        for task in runner.MANUAL:
            row = ttk.Frame(manual)
            row.pack(fill="x", pady=7)
            state = tk.StringVar(value="NOT TESTED")
            note = tk.StringVar()
            ttk.Label(row, text=task, wraplength=620).pack(anchor="w")
            line = ttk.Frame(row)
            line.pack(fill="x", pady=3)
            ttk.Combobox(line, state="readonly", textvariable=state, width=15,
                         values=("NOT TESTED", "PASS", "FAIL")).pack(side="left")
            ttk.Entry(line, textvariable=note).pack(side="left", fill="x", expand=True, padx=(8, 0))
            self.manual.append((task, state, note))
        ttk.Label(manual, text="Notes and statuses are included in exported reports, not saved to your game.",
                  wraplength=620).pack(anchor="w", pady=14)
        root.after(100, self.poll)

    def set_log(self, text):
        self.log.configure(state="normal")
        self.log.delete("1.0", "end")
        self.log.insert("1.0", text)
        self.log.configure(state="disabled")

    def detail(self, _=None):
        selected = self.table.selection()
        if selected:
            row = self.rows.get(selected[0])
            if row:
                self.set_log(row["output"] or "No additional output.")

    def choose_zip(self):
        path = filedialog.askopenfilename(title="Choose an install ZIP",
                                         filetypes=[("Pocket Archivist ZIP", "*.zip")])
        if path:
            self.start(Path(path))

    def start(self, candidate=None):
        if self.running:
            return
        self.running = True
        self.candidate_button.configure(state="disabled")
        self.run_button.configure(state="disabled")
        self.export_button.configure(state="disabled")
        self.table.delete(*self.table.get_children())
        self.rows.clear()
        self.status.set("Running offline regression checks…")
        self.set_log("Each test runs in a fresh Lua process.")
        self.progress.start(12)

        def work():
            try:
                report = runner.run(lambda row: self.events.put(("row", row)), candidate)
                self.events.put(("done", report))
            except Exception as exc:
                self.events.put(("error", str(exc)))
        threading.Thread(target=work, daemon=True).start()

    def finish(self):
        self.running = False
        self.progress.stop()
        self.run_button.configure(state="normal")
        self.candidate_button.configure(state="normal")

    def poll(self):
        try:
            while True:
                event, value = self.events.get_nowait()
                if event == "row":
                    key = self.table.insert("", "end", values=(value["status"], value["name"],
                                            value["seconds"]), tags=(value["status"],))
                    self.rows[key] = value
                    self.table.see(key)
                elif event == "done":
                    if self.report and self.report["source_sha256"] != value["source_sha256"]:
                        for _, state, note in self.manual:
                            state.set("NOT TESTED")
                            note.set("")
                    self.report = value
                    counts = {s: sum(r["status"] == s for r in value["checks"])
                              for s in ("PASS", "FAIL", "BLOCKED", "SKIP")}
                    self.status.set(f'Addon v{value["version"]} | ' + " · ".join(
                        f"{n} {s.lower()}" for s, n in counts.items()) + " | In-game checks separate")
                    self.finish()
                    self.export_button.configure(state="normal")
                    self.set_log("Select a result for details. Skipped checks are not passes.")
                else:
                    self.finish()
                    self.status.set("Run interrupted — no complete report")
                    self.set_log(value)
        except queue.Empty:
            pass
        self.root.after(100, self.poll)

    def export(self):
        if not self.report:
            return
        name = filedialog.asksaveasfilename(defaultextension=".json",
                   initialfile=f'PA-{self.report["version"]}-test-report.json',
                   filetypes=[("Test report", "*.json")])
        if not name:
            return
        report = dict(self.report, manual=[dict(task=t, status=s.get(), note=n.get())
                                           for t,s,n in self.manual])
        try:
            Path(name).write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8")
        except OSError as exc:
            messagebox.showerror("Report not saved", str(exc))


if __name__ == "__main__":
    window = tk.Tk()
    App(window)
    window.mainloop()
