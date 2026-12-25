// Closed <details> hide their content from print even with display overrides, so open them for the print job and restore after.
const reopened: HTMLDetailsElement[] = [];
window.addEventListener('beforeprint', () => { document.querySelectorAll('details:not([open])').forEach((d) => { (d as HTMLDetailsElement).open = true; reopened.push(d as HTMLDetailsElement); }); });
window.addEventListener('afterprint', () => { while (reopened.length) reopened.pop()!.open = false; });
export {};
