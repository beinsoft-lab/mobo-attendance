const fs = require('fs');
const path = require('path');

const input = process.argv[2];
const output = process.argv[3];

if (!input || !output) {
  console.error('Usage: node tools/generate_manual_pdf.js <input.md> <output.pdf>');
  process.exit(1);
}

const PAGE_WIDTH = 595.28;
const PAGE_HEIGHT = 841.89;
const MARGIN = 48;
const CONTENT_WIDTH = PAGE_WIDTH - MARGIN * 2;
const LINE_GAP = 4;

function sanitize(text) {
  return text
    .replace(/\*\*/g, '')
    .replace(/`([^`]+)`/g, '$1')
    .replace(/\u2013|\u2014/g, '-')
    .replace(/\u2018|\u2019/g, "'")
    .replace(/\u201c|\u201d/g, '"')
    .replace(/\u2713/g, 'v')
    .replace(/\u00a0/g, ' ')
    .replace(/[^\x09\x0A\x0D\x20-\x7E]/g, '');
}

function escapePdf(text) {
  return sanitize(text).replace(/\\/g, '\\\\').replace(/\(/g, '\\(').replace(/\)/g, '\\)');
}

function textWidth(text, size) {
  return sanitize(text).length * size * 0.48;
}

function wrapText(text, size, width) {
  const words = sanitize(text).trim().split(/\s+/).filter(Boolean);
  const lines = [];
  let current = '';

  for (const word of words) {
    const candidate = current ? `${current} ${word}` : word;
    if (textWidth(candidate, size) <= width || !current) {
      current = candidate;
    } else {
      lines.push(current);
      current = word;
    }
  }

  if (current) lines.push(current);
  return lines.length ? lines : [''];
}

function parseTable(lines, index) {
  const rows = [];
  let i = index;

  while (i < lines.length && lines[i].trim().startsWith('|')) {
    const raw = lines[i].trim();
    const cells = raw
      .replace(/^\|/, '')
      .replace(/\|$/, '')
      .split('|')
      .map((cell) => sanitize(cell.trim()));
    const isSeparator = cells.every((cell) => /^:?-{3,}:?$/.test(cell));
    if (!isSeparator) rows.push(cells);
    i += 1;
  }

  return { rows, nextIndex: i };
}

class PdfDoc {
  constructor() {
    this.pages = [];
    this.commands = [];
    this.y = PAGE_HEIGHT - MARGIN;
    this.pageNumber = 0;
    this.addPage();
  }

  addPage() {
    if (this.commands.length) this.pages.push(this.commands.join('\n'));
    this.pageNumber += 1;
    this.commands = [];
    this.y = PAGE_HEIGHT - MARGIN;
    this.setColor(0, 0, 0);
    this.text(`Mobo Attendance - Buku Panduan Barcode dan Scanner`, MARGIN, 24, 8, 'F1');
    this.text(`Halaman ${this.pageNumber}`, PAGE_WIDTH - MARGIN - 48, 24, 8, 'F1');
  }

  finishPage() {
    if (this.commands.length) this.pages.push(this.commands.join('\n'));
  }

  ensureSpace(height) {
    if (this.y - height < MARGIN + 24) this.addPage();
  }

  setColor(r, g, b) {
    this.commands.push(`${r} ${g} ${b} rg`);
  }

  rect(x, y, w, h, fill = false) {
    this.commands.push(`${x.toFixed(2)} ${y.toFixed(2)} ${w.toFixed(2)} ${h.toFixed(2)} re ${fill ? 'f' : 'S'}`);
  }

  line(x1, y1, x2, y2) {
    this.commands.push(`${x1.toFixed(2)} ${y1.toFixed(2)} m ${x2.toFixed(2)} ${y2.toFixed(2)} l S`);
  }

  text(value, x, y, size = 10, font = 'F1') {
    this.commands.push(`BT /${font} ${size} Tf 1 0 0 1 ${x.toFixed(2)} ${y.toFixed(2)} Tm (${escapePdf(value)}) Tj ET`);
  }

  paragraph(text, options = {}) {
    const size = options.size || 10;
    const font = options.font || 'F1';
    const indent = options.indent || 0;
    const width = options.width || CONTENT_WIDTH - indent;
    const before = options.before || 0;
    const after = options.after ?? 8;
    const lineHeight = options.lineHeight || size + LINE_GAP;
    const lines = wrapText(text, size, width);
    this.ensureSpace(before + lines.length * lineHeight + after);
    this.y -= before;
    for (const line of lines) {
      this.y -= lineHeight;
      this.text(line, MARGIN + indent, this.y, size, font);
    }
    this.y -= after;
  }

  heading(text, level) {
    const sizes = { 1: 22, 2: 16, 3: 12 };
    const size = sizes[level] || 11;
    const before = level === 1 ? 16 : 12;
    const after = level === 1 ? 10 : 6;
    this.paragraph(text, { size, font: 'F2', before, after, lineHeight: size + 5 });
    if (level <= 2) {
      this.ensureSpace(8);
      this.line(MARGIN, this.y + 4, PAGE_WIDTH - MARGIN, this.y + 4);
      this.y -= 4;
    }
  }

  bullet(text, indent = 14) {
    const size = 10;
    const lines = wrapText(text, size, CONTENT_WIDTH - indent - 12);
    const lineHeight = size + LINE_GAP;
    this.ensureSpace(lines.length * lineHeight + 6);
    this.y -= lineHeight;
    this.text('-', MARGIN + indent - 12, this.y, size, 'F1');
    this.text(lines[0], MARGIN + indent, this.y, size, 'F1');
    for (let i = 1; i < lines.length; i += 1) {
      this.y -= lineHeight;
      this.text(lines[i], MARGIN + indent, this.y, size, 'F1');
    }
    this.y -= 3;
  }

  checklist(text) {
    const size = 10;
    const lines = wrapText(text, size, CONTENT_WIDTH - 30);
    const lineHeight = size + LINE_GAP;
    this.ensureSpace(lines.length * lineHeight + 8);
    this.y -= lineHeight;
    this.rect(MARGIN + 2, this.y - 1, 8, 8, false);
    this.text(lines[0], MARGIN + 18, this.y, size, 'F1');
    for (let i = 1; i < lines.length; i += 1) {
      this.y -= lineHeight;
      this.text(lines[i], MARGIN + 18, this.y, size, 'F1');
    }
    this.y -= 4;
  }

  screenshot(label) {
    const height = 58;
    this.ensureSpace(height + 14);
    this.y -= height;
    this.setColor(0.95, 0.97, 1);
    this.rect(MARGIN, this.y, CONTENT_WIDTH, height, true);
    this.setColor(0.2, 0.36, 0.62);
    this.rect(MARGIN, this.y, CONTENT_WIDTH, height, false);
    this.text(`Placeholder screenshot: ${label}`, MARGIN + 14, this.y + 30, 10, 'F2');
    this.setColor(0, 0, 0);
    this.y -= 12;
  }

  table(rows) {
    if (!rows.length) return;

    const cols = Math.max(...rows.map((row) => row.length));
    const colWidth = CONTENT_WIDTH / cols;
    const size = 8.5;
    const padding = 5;
    const lineHeight = size + 3;

    rows.forEach((row, rowIndex) => {
      const cellLines = Array.from({ length: cols }, (_, i) =>
        wrapText(row[i] || '', size, colWidth - padding * 2)
      );
      const rowHeight = Math.max(...cellLines.map((lines) => lines.length)) * lineHeight + padding * 2;
      this.ensureSpace(rowHeight + 8);
      this.y -= rowHeight;

      if (rowIndex === 0) {
        this.setColor(0.92, 0.94, 0.97);
        this.rect(MARGIN, this.y, CONTENT_WIDTH, rowHeight, true);
        this.setColor(0, 0, 0);
      }

      for (let c = 0; c < cols; c += 1) {
        const x = MARGIN + c * colWidth;
        this.rect(x, this.y, colWidth, rowHeight, false);
        const font = rowIndex === 0 ? 'F2' : 'F1';
        cellLines[c].forEach((line, lineIndex) => {
          this.text(line, x + padding, this.y + rowHeight - padding - size - lineIndex * lineHeight, size, font);
        });
      }
    });
    this.y -= 10;
  }

  horizontalRule() {
    this.ensureSpace(16);
    this.y -= 8;
    this.line(MARGIN, this.y, PAGE_WIDTH - MARGIN, this.y);
    this.y -= 8;
  }

  write(filePath) {
    this.finishPage();
    const objects = [];

    const addObject = (body) => {
      objects.push(body);
      return objects.length;
    };

    const fontRegular = addObject('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');
    const fontBold = addObject('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>');
    const pageRefs = [];

    for (const content of this.pages) {
      const stream = Buffer.from(content, 'latin1');
      const contentRef = addObject(`<< /Length ${stream.length} >>\nstream\n${content}\nendstream`);
      const pageRef = addObject(
        `<< /Type /Page /Parent PAGES_REF 0 R /MediaBox [0 0 ${PAGE_WIDTH} ${PAGE_HEIGHT}] ` +
          `/Resources << /Font << /F1 ${fontRegular} 0 R /F2 ${fontBold} 0 R >> >> /Contents ${contentRef} 0 R >>`
      );
      pageRefs.push(pageRef);
    }

    const pagesRef = addObject(`<< /Type /Pages /Kids [${pageRefs.map((ref) => `${ref} 0 R`).join(' ')}] /Count ${pageRefs.length} >>`);
    const catalogRef = addObject(`<< /Type /Catalog /Pages ${pagesRef} 0 R >>`);

    for (let i = 0; i < objects.length; i += 1) {
      objects[i] = objects[i].replace(/PAGES_REF/g, String(pagesRef));
    }

    let pdf = '%PDF-1.4\n';
    const offsets = [0];
    objects.forEach((body, index) => {
      offsets.push(Buffer.byteLength(pdf, 'latin1'));
      pdf += `${index + 1} 0 obj\n${body}\nendobj\n`;
    });
    const xrefOffset = Buffer.byteLength(pdf, 'latin1');
    pdf += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
    for (let i = 1; i < offsets.length; i += 1) {
      pdf += `${String(offsets[i]).padStart(10, '0')} 00000 n \n`;
    }
    pdf += `trailer\n<< /Size ${objects.length + 1} /Root ${catalogRef} 0 R >>\nstartxref\n${xrefOffset}\n%%EOF\n`;

    fs.writeFileSync(filePath, Buffer.from(pdf, 'latin1'));
  }
}

const source = fs.readFileSync(input, 'utf8').split(/\r?\n/);
const doc = new PdfDoc();

for (let i = 0; i < source.length; i += 1) {
  const line = source[i];
  const trimmed = line.trim();

  if (!trimmed) {
    doc.y -= 3;
    continue;
  }

  if (trimmed.startsWith('|')) {
    const parsed = parseTable(source, i);
    doc.table(parsed.rows);
    i = parsed.nextIndex - 1;
    continue;
  }

  const screenshot = trimmed.match(/^\[Screenshot:\s*(.+)\]$/);
  if (screenshot) {
    doc.screenshot(screenshot[1]);
    continue;
  }

  if (/^- \[ \]\s+/.test(trimmed)) {
    doc.checklist(trimmed.replace(/^- \[ \]\s+/, ''));
    continue;
  }

  if (/^- /.test(trimmed)) {
    doc.bullet(trimmed.replace(/^- /, ''));
    continue;
  }

  if (/^\d+\.\s+/.test(trimmed)) {
    doc.paragraph(trimmed, { indent: 12, after: 4 });
    continue;
  }

  if (/^#{1,6}\s+/.test(trimmed)) {
    const level = trimmed.match(/^#+/)[0].length;
    doc.heading(trimmed.replace(/^#{1,6}\s+/, ''), Math.min(level, 3));
    continue;
  }

  if (/^---+$/.test(trimmed)) {
    doc.horizontalRule();
    continue;
  }

  doc.paragraph(trimmed);
}

fs.mkdirSync(path.dirname(output), { recursive: true });
doc.write(output);
console.log(`Generated ${output}`);
