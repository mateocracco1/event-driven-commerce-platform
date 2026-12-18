import { Component, ElementRef, inject, OnInit, signal, ViewChild } from '@angular/core';
import { CommonModule } from '@angular/common';
import { MatButtonModule } from '@angular/material/button';
import { MatCardModule } from '@angular/material/card';
import { MatIconModule } from '@angular/material/icon';
import { MatProgressSpinnerModule } from '@angular/material/progress-spinner';
import { MatSlideToggleModule, MatSlideToggleChange } from '@angular/material/slide-toggle';
import { MatTooltipModule } from '@angular/material/tooltip';
import { Chart, registerables } from 'chart.js';
import html2canvas from 'html2canvas';
import { jsPDF } from 'jspdf';
import { SalesReportService } from '../../../services/sales-report.service';
import { KpiMetric, MonthlySalesReportResponse } from '../../../core/models/sales-report.model';

Chart.register(...registerables);

interface MonthOption {
  value: number;
  label: string;
}

@Component({
  selector: 'app-reports',
  standalone: true,
  imports: [
    CommonModule,
    MatButtonModule,
    MatCardModule,
    MatIconModule,
    MatProgressSpinnerModule,
    MatSlideToggleModule,
    MatTooltipModule,
  ],
  templateUrl: './reports.html',
  styleUrl: './reports.scss',
})
export class ReportsComponent implements OnInit {
  private service = inject(SalesReportService);

  @ViewChild('chartCanvas') chartCanvas?: ElementRef<HTMLCanvasElement>;
  private chart?: Chart;

  report = signal<MonthlySalesReportResponse | null>(null);
  loading = signal(false);
  error = signal<string | null>(null);

  year = signal(new Date().getFullYear());
  month = signal(new Date().getMonth() + 1);
  compareEnabled = signal(false);

  years: number[] = [];

  readonly months: MonthOption[] = [
    { value: 1, label: 'Enero' },
    { value: 2, label: 'Febrero' },
    { value: 3, label: 'Marzo' },
    { value: 4, label: 'Abril' },
    { value: 5, label: 'Mayo' },
    { value: 6, label: 'Junio' },
    { value: 7, label: 'Julio' },
    { value: 8, label: 'Agosto' },
    { value: 9, label: 'Septiembre' },
    { value: 10, label: 'Octubre' },
    { value: 11, label: 'Noviembre' },
    { value: 12, label: 'Diciembre' },
  ];

  private readonly monthShortNames = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];

  private moneyFormatter = new Intl.NumberFormat('es-AR', {
    style: 'currency',
    currency: 'ARS',
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  });

  private compactFormatter = new Intl.NumberFormat('es-AR', {
    style: 'currency',
    currency: 'ARS',
    notation: 'compact',
    maximumFractionDigits: 1,
  });

  private integerFormatter = new Intl.NumberFormat('es-AR', { maximumFractionDigits: 0 });

  private percentFormatter = new Intl.NumberFormat('es-AR', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  });

  ngOnInit(): void {
    const currentYear = new Date().getFullYear();
    this.years = Array.from({ length: 6 }, (_, i) => currentYear - i);
    this.loadReport();
  }

  ngOnDestroy(): void {
    this.destroyChart();
  }

  loadReport(): void {
    this.loading.set(true);
    this.error.set(null);

    this.service.getMonthlySalesReport(this.year(), this.month()).subscribe({
      next: (data) => {
        this.report.set(data);
        this.loading.set(false);
        setTimeout(() => this.renderChart(), 0);
      },
      error: () => {
        this.loading.set(false);
        this.report.set(null);
        this.error.set('No se pudo cargar el informe. Intente nuevamente.');
        this.destroyChart();
      },
    });
  }

  onMonthChange(event: Event): void {
    const value = Number((event.target as HTMLSelectElement).value);
    this.month.set(value);
    this.loadReport();
  }

  onYearChange(event: Event): void {
    const value = Number((event.target as HTMLSelectElement).value);
    this.year.set(value);
    this.loadReport();
  }

  onCompareChange(event: MatSlideToggleChange): void {
    this.compareEnabled.set(event.checked);
  }

  // ── Formato ──────────────────────────────────────────────

  formatMoney(value: number): string {
    return this.moneyFormatter.format(value);
  }

  formatCount(value: number): string {
    return this.integerFormatter.format(value);
  }

  formatPercent(value: number): string {
    return this.percentFormatter.format(value) + '%';
  }

  variationInfo(metric: KpiMetric): { label: string; cssClass: string; icon: string } {
    const pct = metric.variacionPorcentual;

    // Sin datos en el período actual (nada que comparar)
    if (metric.estadoComparacion === 'SIN_DATOS') {
      return { label: 'Sin datos', cssClass: 'variation-neutral', icon: '' };
    }

    // Período anterior sin datos
    if (metric.estadoComparacion === 'SIN_COMPARATIVO' || pct == null) {
      const prev = this.previousPeriod();
      return {
        label: `Sin datos en ${this.monthName(prev.month)} ${prev.year}`,
        cssClass: 'variation-neutral',
        icon: ''
      };
    }

    if (pct > 0) {
      return { label: '+' + this.percentFormatter.format(pct) + '%', cssClass: 'variation-up', icon: 'arrow_upward' };
    }

    if (pct < 0) {
      return { label: this.percentFormatter.format(pct) + '%', cssClass: 'variation-down', icon: 'arrow_downward' };
    }

    return { label: '0,00%', cssClass: 'variation-neutral', icon: '' };
  }

  monthName(month: number): string {
    return this.months[month - 1]?.label ?? String(month);
  }

  private previousPeriod(): { month: number; year: number } {
    const m = this.month();
    const y = this.year();
    return m === 1 ? { month: 12, year: y - 1 } : { month: m - 1, year: y };
  }

  subtitleText(): string {
    const r = this.report();
    const generated = r ? new Date(r.generatedAt) : new Date();
    return `${this.monthName(this.month())} ${this.year()} · Generado el ${generated.toLocaleString('es-AR')}`;
  }

  // ── Gráfico ──────────────────────────────────────────────

  private renderChart(): void {
    this.destroyChart();

    const data = this.report();
    const canvas = this.chartCanvas?.nativeElement;
    if (!data || data.sinDatos || !canvas) {
      return;
    }

    this.chart = new Chart(canvas, {
      type: 'line',
      data: {
        labels: data.tendenciaVentasDiarias.map((p) => this.formatDayLabel(p.fecha)),
        datasets: [
          {
            label: 'Ingresos aprobados',
            data: data.tendenciaVentasDiarias.map((p) => p.ingresos),
            borderColor: '#1976d2',
            backgroundColor: 'rgba(25, 118, 210, 0.12)',
            fill: true,
            tension: 0.3,
            borderWidth: 2,
            pointRadius: 2,
            pointBackgroundColor: '#1976d2',
          },
        ],
      },
      options: {
        responsive: true,
        maintainAspectRatio: false,
        plugins: {
          legend: { display: false },
          tooltip: {
            callbacks: {
              label: (ctx) => this.formatMoney(Number(ctx.parsed.y)),
            },
          },
        },
        scales: {
          x: { grid: { display: false } },
          y: {
            beginAtZero: true,
            ticks: { callback: (value) => this.formatMoneyCompact(Number(value)) },
          },
        },
      },
    });
  }

  private formatMoneyCompact(value: number): string {
    return this.compactFormatter.format(value);
  }

  private formatDayLabel(fecha: string): string {
    const [year, month, day] = fecha.split('-').map(Number);
    const dayStr = String(day).padStart(2, '0');
    return `${dayStr} ${this.monthShortNames[month - 1]}`;
  }

  private destroyChart(): void {
    if (this.chart) {
      this.chart.destroy();
      this.chart = undefined;
    }
  }

  // ── PDF ──────────────────────────────────────────────────

  async downloadPdf(): Promise<void> {
    const element = document.getElementById('report-export');
    if (!element) {
      return;
    }

    const canvas = await html2canvas(element, {
      scale: 2,
      useCORS: true,
      backgroundColor: '#ffffff',
    });

    const imgData = canvas.toDataURL('image/png');
    const pdf = new jsPDF('p', 'mm', 'a4');
    const pageWidth = pdf.internal.pageSize.getWidth();
    const pageHeight = pdf.internal.pageSize.getHeight();

    const margin = 12;
    const footerH = 14;

    // ── Encabezado ────────────────────────────────────────
    const logoX = margin;
    const logoY = 8;
    const logoW = 34;
    const logoH = 20;
    const headerBottomY = logoY + 28;

    // Recuadro reservado para el logo de la empresa
    pdf.setDrawColor(170, 170, 170);
    pdf.setLineWidth(0.4);
    pdf.rect(logoX, logoY, logoW, logoH);
    pdf.setFont('helvetica', 'bold');
    pdf.setFontSize(10);
    pdf.setTextColor(150, 150, 150);
    pdf.text('LOGO', logoX + logoW / 2, logoY + logoH / 2, { align: 'center', baseline: 'middle' });

    // Título y período/fecha a la derecha del logo
    const textX = logoX + logoW + 8;
    pdf.setFont('helvetica', 'bold');
    pdf.setFontSize(15);
    pdf.setTextColor(44, 62, 80); // #2c3e50
    pdf.text('Informe Mensual de Ventas y Rendimiento', textX, logoY + 9, { align: 'left' });

    pdf.setFont('helvetica', 'normal');
    pdf.setFontSize(10);
    pdf.setTextColor(120, 120, 120);
    pdf.text(this.subtitleText(), textX, logoY + 16, { align: 'left' });

    // Línea divisoria bajo el encabezado
    pdf.setDrawColor(200, 200, 200);
    pdf.setLineWidth(0.2);
    pdf.line(margin, headerBottomY, pageWidth - margin, headerBottomY);

    // ── Cuerpo (imagen) con soporte multi-página ──────────
    const contentTop = headerBottomY + 6;
    const contentBottom = pageHeight - footerH;
    const imgWidth = pageWidth - margin * 2;
    const imgHeight = (canvas.height * imgWidth) / canvas.width;

    let remainingH = imgHeight;
    let sliceTopPx = 0;
    let pageTopY = contentTop;

    const addSlice = (yPx: number, hPx: number, yMm: number, hMm: number) => {
      const slice = document.createElement('canvas');
      slice.width = canvas.width;
      slice.height = Math.ceil(hPx);
      const ctx = slice.getContext('2d')!;
      ctx.fillStyle = '#ffffff';
      ctx.fillRect(0, 0, slice.width, slice.height);
      ctx.drawImage(canvas, 0, yPx, canvas.width, slice.height, 0, 0, canvas.width, slice.height);
      pdf.addImage(slice.toDataURL('image/png'), 'PNG', margin, yMm, imgWidth, hMm);
    };

    while (remainingH > 0) {
      const available = contentBottom - pageTopY;
      const sliceHmm = Math.min(remainingH, available);
      const slicePx = (sliceHmm / imgHeight) * canvas.height;
      addSlice(sliceTopPx, slicePx, pageTopY, sliceHmm);

      remainingH -= sliceHmm;
      sliceTopPx += slicePx;

      if (remainingH > 0) {
        pdf.addPage();
        pageTopY = margin;
      }
    }

    // ── Pie de página en todas las páginas ────────────────
    const totalPages = pdf.getNumberOfPages();
    for (let i = 1; i <= totalPages; i++) {
      pdf.setPage(i);
      const footerLineY = pageHeight - footerH;
      pdf.setDrawColor(200, 200, 200);
      pdf.setLineWidth(0.2);
      pdf.line(margin, footerLineY, pageWidth - margin, footerLineY);

      pdf.setFont('helvetica', 'normal');
      pdf.setFontSize(8);
      pdf.setTextColor(130, 130, 130);
      pdf.text('Informe Mensual de Ventas', margin, footerLineY + 6, { align: 'left' });
      pdf.text(`Página ${i} de ${totalPages}`, pageWidth - margin, footerLineY + 6, { align: 'right' });
    }

    pdf.save(`informe-ventas-${this.year()}-${this.month()}.pdf`);
  }
}
