/// Small helpers shared by the planner's fold-out panels.

export function readStored(key, decode) {
  try {
    return decode(localStorage.getItem(key));
  } catch {
    return decode(null);
  }
}

/// Returns false when the browser refuses, so the caller can say so.
export function writeStored(key, value) {
  try {
    localStorage.setItem(key, JSON.stringify(value));
    return true;
  } catch {
    return false;
  }
}

export function parseJson(text) {
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}

/// Builds an element. Text always goes in as text, never as markup.
export function el(tag, properties = {}, ...children) {
  const { dataset, ...rest } = properties;
  const node = Object.assign(document.createElement(tag), rest);
  Object.assign(node.dataset, dataset);
  node.append(...children.filter((child) => child != null && child !== false));
  return node;
}

/// Fetches a bundled data file once. A failed load can be tried again.
export function lazyJson(url) {
  let pending = null;
  return () => {
    pending ??= fetch(url).then((response) => {
      if (!response.ok) throw new Error(`Could not load ${url}`);
      return response.json();
    });
    pending.catch(() => {
      pending = null;
    });
    return pending;
  };
}
