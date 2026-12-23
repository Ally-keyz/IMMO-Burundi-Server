import { jsPDF } from 'jspdf';

/** Everything a booking receipt needs to be rendered and downloaded. */
export interface BookingReceipt {
  reference: string;
  propertyTitle: string;
  agentName: string;
  agentPhones: string[];
  date: string;
  time: string;
  people: number;
  notes?: string;
}

/** Result of a successfully placed visit, before the agent/title are joined in. */
export interface PlacedVisit {
  reference: string;
  date: string;
  time: string;
  people: number;
}

const INK: [number, number, number] = [11, 14, 26]; // #0B0E1A
const MUTED: [number, number, number] = [107, 114, 128]; // #6B7280
const ACCENT: [number, number, number] = [255, 214, 10]; // #FFD60A
const LINE: [number, number, number] = [229, 231, 235]; // #E5E7EB

/** Renders a visit-booking receipt as a PDF and triggers a browser download. */
export function downloadBookingReceipt(receipt: BookingReceipt): void {
  const doc = new jsPDF({ unit: 'pt', format: 'a5' });
  const pageWidth = doc.internal.pageSize.getWidth();

  const wrapText = (text: string, x: number, y: number, maxWidth: number) => {
    const lines = doc.splitTextToSize(text, maxWidth);
    doc.text(lines, x, y);
    return lines.length * 14;
  };

  let y = 36;

  // Header band.
  doc.setFillColor(...INK);
  doc.roundedRect(36, y, pageWidth - 72, 60, 6, 6, 'F');
  doc.setTextColor(...ACCENT);
  doc.setFont('helvetica', 'bold');
  doc.setFontSize(18);
  doc.text('IMMO BURUNDI', 52, y + 24);
  doc.setTextColor(255, 255, 255);
  doc.setFont('helvetica', 'normal');
  doc.setFontSize(11);
  doc.text('Visit booking receipt', 52, y + 42);
  y += 84;

  doc.setTextColor(...MUTED);
  doc.setFontSize(10);
  doc.text('Visit reference', 36, y);
  y += 14;
  doc.setTextColor(...INK);
  doc.setFont('helvetica', 'bold');
  doc.setFontSize(16);
  y += wrapText(receipt.reference, 36, y, pageWidth - 72) + 12;

  const drawRow = (label: string, value: string) => {
    doc.setFontSize(10);
    doc.setFont('helvetica', 'normal');
    doc.setTextColor(...MUTED);
    doc.text(label, 36, y);
    doc.setFont('helvetica', 'bold');
    doc.setTextColor(...INK);
    doc.setFontSize(11);
    y += wrapText(value, 156, y, pageWidth - 156 - 36);
    y += 12;
  };

  doc.setDrawColor(...LINE);
  doc.line(36, y, pageWidth - 36, y);
  y += 22;

  drawRow('Property', receipt.propertyTitle || '—');
  drawRow('Date', receipt.date || '—');
  drawRow('Time', receipt.time || '—');
  drawRow('People', String(receipt.people || 1));
  drawRow('Agent', receipt.agentName || 'IMMO BURUNDI');
  if (receipt.agentPhones.length) drawRow('Contact', receipt.agentPhones.join('  •  '));
  if (receipt.notes) drawRow('Note', receipt.notes);

  doc.line(36, y, pageWidth - 36, y);
  y += 20;

  doc.setFont('helvetica', 'normal');
  doc.setFontSize(9);
  doc.setTextColor(...MUTED);
  const footer = 'Please contact the agent at the number above to confirm your appointment. Keep this receipt for reference.';
  const footerLines = doc.splitTextToSize(footer, pageWidth - 72);
  doc.text(footerLines, 36, y);

  const safeRef = receipt.reference.replace(/[^A-Za-z0-9_-]/g, '');
  doc.save(`visit-receipt-${safeRef}.pdf`);
}
