import { extractText, getDocumentProxy } from 'unpdf';
import { UserError } from './errors.js';

// Vercel rejects request bodies over 4.5 MB, so stop a little below that.
export const MAX_PDF_BYTES = 4 * 1024 * 1024;
// Roughly 30,000 tokens. Keeps the cost of one deck small and predictable.
export const MAX_CHARS = 120_000;
export const MIN_CHARS = 80;
// Scanned PDFs are sent as page images, which cost more per page.
export const MAX_SCANNED_PAGES = 20;

export function fromNotes(notes) {
  const text = typeof notes === 'string' ? notes.trim() : '';
  if (text.length < MIN_CHARS) {
    throw new UserError(400, 'Please paste a little more text, at least a few sentences.');
  }
  checkLength(text);
  return { kind: 'text', text };
}

/** Reads the PDF's text. A scan has none, so it is passed on as a PDF for Claude to look at. */
export async function fromPdf(bytes) {
  if (bytes.length > MAX_PDF_BYTES) {
    throw new UserError(413, 'That PDF is over 4 MB. Try a smaller file or split it up.');
  }
  if (Buffer.from(bytes.subarray(0, 1024)).indexOf('%PDF-') === -1) {
    throw new UserError(400, "That file doesn't look like a PDF.");
  }
  // pdf.js takes ownership of the array it is given, so keep our own copy.
  const original = Buffer.from(bytes);

  let text;
  let pages;
  try {
    const pdf = await getDocumentProxy(new Uint8Array(bytes));
    const result = await extractText(pdf, { mergePages: true });
    text = result.text.trim();
    pages = result.totalPages;
  } catch (error) {
    if (error?.name === 'PasswordException') {
      throw new UserError(400, 'That PDF is password protected. Remove the password and try again.');
    }
    throw new UserError(400, "That PDF couldn't be read. It may be damaged.");
  }

  if (text.length >= Math.max(MIN_CHARS, pages * 40)) {
    checkLength(text);
    return { kind: 'text', text };
  }
  if (pages > MAX_SCANNED_PAGES) {
    throw new UserError(
      413,
      `That PDF is a scan with ${pages} pages. Scans can have up to ${MAX_SCANNED_PAGES} pages.`,
    );
  }
  return { kind: 'pdf', data: original.toString('base64') };
}

function checkLength(text) {
  if (text.length > MAX_CHARS) {
    throw new UserError(
      413,
      'That is a lot of text for one deck. Try one chapter at a time (about 40 pages).',
    );
  }
}
