(() => {
  "use strict";

  // Keep these routes aligned with the existing IRIS REST API.
  const API = {
    humidity: "/api/humidity",
    issues: "/api/issues",
    nextLot: "/api/next-expiring",
    humidityHistory: "/api/humidity-history/LOC-WARE-001",
    supplierPerformance: "/api/supplier-performance",
    supplierIssueProcess: "/api/supplier-late-delivery-issues/process",
    revenue: "/api/revenue"
  };

  const SUPPLIER_ALERT_THRESHOLD = 90;
  const el = {};
  let humidityChartInstance = null;
  let refreshInProgress = false;
  const decisionState = {};

  const byId = id => document.getElementById(id);
  const bindElements = () => [
    "connection-status", "last-updated", "refresh-button", "today-label", "backend-notice",
    "humidity-kpi", "humidity-kpi-status", "humidity-kpi-location", "humidity-value",
    "humidity-status", "humidity-warehouse", "humidity-temperature", "humidity-precipitation",
    "humidity-observation", "humidity-alert-list", "humidity-chart", "humidity-history-state",
    "issues-state", "issue-list", "alert-count", "supplier-overall-rate", "supplier-delivery-count",
    "supplier-performance-state", "supplier-alert-list", "next-lot-form", "next-lot-product",
    "next-lot-as-of", "next-lot-state", "next-lot-result", "next-lot-summary",
    "next-lot-summary-note", "find-next-expiry-button", "find-by-date-button",
    "revenue-value", "revenue-note", "decision-title", "decision-summary-text"
  ].forEach(id => { el[id.replace(/-([a-z])/g, (_, c) => c.toUpperCase())] = byId(id); });

  function records(payload) {
    if (Array.isArray(payload)) return payload;
    return payload?.value || payload?.values || payload?.observations || [];
  }

  async function fetchJSON(url, options = {}) {
    const response = await fetch(url, {
      cache: "no-store",
      headers: { Accept: "application/json", ...(options.headers || {}) },
      ...options
    });
    const body = await response.text();
    let data;
    try { data = body ? JSON.parse(body) : {}; }
    catch { throw new Error(`Invalid JSON from ${url}`); }
    if (!response.ok || data?.success === false) {
      throw new Error(data?.error || `Request failed (${response.status})`);
    }
    return data;
  }

  function setPill(node, status) {
    if (!node) return;
    const value = String(status || "NORMAL").toUpperCase();
    const tone = value.includes("CRIT") ? "critical" : value.includes("WARN") ? "warning" : "normal";
    node.className = `status-pill ${tone}`;
    node.textContent = value;
  }

  function formatDate(value) {
    if (!value) return "--";
    const date = new Date(value);
    return Number.isNaN(date.getTime())
      ? String(value)
      : date.toLocaleString([], { dateStyle: "medium", timeStyle: "short" });
  }

  function todayISO() {
    const date = new Date();
    return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, "0")}-${String(date.getDate()).padStart(2, "0")}`;
  }

  function escapeHTML(value) {
    return String(value ?? "").replace(/[&<>"']/g, char => ({
      "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;"
    }[char]));
  }

  function initialize() {
    bindElements();
    el.todayLabel.textContent = new Date().toLocaleDateString([], {
      weekday: "long", day: "numeric", month: "long", year: "numeric"
    });
    if (el.nextLotAsOf && !el.nextLotAsOf.value) el.nextLotAsOf.value = todayISO();

    el.refreshButton?.addEventListener("click", refreshAll);
    el.nextLotForm?.addEventListener("submit", event => {
      event.preventDefault();
      const productId = el.nextLotProduct.value.trim();
      if (!productId) {
        el.nextLotState.textContent = "Enter a Product ID to search.";
        el.nextLotProduct.focus();
        return;
      }
      searchNextLot(productId, "product");
    });
    el.findByDateButton?.addEventListener("click", () => searchNextLot("", "date"));

    document.querySelectorAll(".nav-link").forEach(link => {
      link.addEventListener("click", () => {
        document.querySelectorAll(".nav-link").forEach(item => item.classList.remove("active"));
        link.classList.add("active");
      });
    });

    refreshAll();
    searchNextLot("", "date");
    window.setInterval(refreshHumidity, 30000);
    window.setInterval(refreshHumidityAlerts, 30000);
    window.setInterval(refreshIssues, 30000);
    window.setInterval(refreshHumidityHistory, 300000);
    window.setInterval(refreshSupplierPerformance, 300000);
  }

  async function refreshAll() {
    if (refreshInProgress) return;
    refreshInProgress = true;
    if (el.refreshButton) el.refreshButton.disabled = true;

    const tasks = await Promise.allSettled([
      refreshHumidity(), refreshHumidityAlerts(), refreshHumidityHistory(),
      refreshIssues(), refreshRevenue(), refreshSupplierPerformance()
    ]);
    await fetchJSON(API.supplierIssueProcess, { method: "POST" });
    const failures = tasks.filter(task => task.status === "rejected").length;
    el.connectionStatus.textContent = failures
      ? `${failures} data source(s) need attention`
      : "Connected to IRIS / SCO";
    el.connectionStatus.classList.toggle("error-text", failures > 0);
    el.backendNotice.hidden = failures === 0;
    if (failures) {
      el.backendNotice.textContent = "Some dashboard data could not be refreshed. Check the affected section for details.";
    }
    el.lastUpdated.textContent = new Date().toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
    refreshInProgress = false;
    if (el.refreshButton) el.refreshButton.disabled = false;
  }

  async function refreshHumidity() {
    const rows = records(await fetchJSON(API.humidity));
    if (!rows.length) throw new Error("No warehouse humidity records returned");
    const row = rows[0];
    const humidity = Number(row.humidity);
    const status = row.humiditystatus || "NORMAL";

    el.humidityKpi.innerHTML = Number.isFinite(humidity) ? `${humidity}<small>%</small>` : "--";
    el.humidityValue.textContent = Number.isFinite(humidity) ? `${humidity}%` : "--%";
    el.humidityWarehouse.textContent = row.warehousename || row.uid || "--";
    el.humidityKpiLocation.textContent = row.warehousename || row.uid || "";
    el.humidityTemperature.textContent = row.temperature == null ? "--" : `${row.temperature}°`;
    el.humidityPrecipitation.textContent = row.precipitation == null ? "--" : `${row.precipitation} mm`;
    el.humidityObservation.textContent = formatDate(row.observationtime);
    setPill(el.humidityStatus, status);
    setPill(el.humidityKpiStatus, status);
    updateDecision({ humidityStatus: status });
  }

  async function refreshHumidityAlerts() {
    const rows = records(await fetchJSON(API.humidity));
    el.humidityAlertList.replaceChildren();
    const alerts = rows.filter(row => /CRIT|WARN/i.test(row.humiditystatus || ""));
    if (!alerts.length) {
      el.humidityAlertList.innerHTML = '<div class="humidity-alert normal">All monitored warehouses are within normal humidity status.</div>';
      return;
    }
    alerts.forEach(row => {
      const status = String(row.humiditystatus || "WARNING").toUpperCase();
      const item = document.createElement("div");
      item.className = `humidity-alert ${status.includes("CRIT") ? "critical" : "warning"}`;
      item.textContent = `${status}: ${row.warehousename || row.uid || "Warehouse"} is at ${row.humidity}% humidity.`;
      el.humidityAlertList.appendChild(item);
    });
  }

  async function refreshHumidityHistory() {
    try {
      const points = records(await fetchJSON(API.humidityHistory));
      if (!points.length) {
        el.humidityHistoryState.textContent = "No historical humidity observations available.";
        return;
      }
      if (!window.Chart || !el.humidityChart) {
        el.humidityHistoryState.textContent = "Chart.js is unavailable. Historical data was received.";
        return;
      }
      const labels = points.map(point => {
        const value = point.observationTime || point.observationtime;
        const date = new Date(value);
        return Number.isNaN(date.getTime())
          ? String(value || "")
          : date.toLocaleDateString([], { day: "numeric", month: "short" });
      });
      const values = points.map(point => Number(point.humidity));
      humidityChartInstance?.destroy();
      humidityChartInstance = new Chart(el.humidityChart, {
        type: "line",
        data: {
          labels,
          datasets: [{
            label: "Humidity %",
            data: values,
            borderColor: "#3268d5",
            backgroundColor: "rgba(50,104,213,.09)",
            fill: true,
            tension: .3,
            pointRadius: 0,
            pointHitRadius: 8,
            borderWidth: 2
          }]
        },
        options: {
          responsive: true,
          maintainAspectRatio: false,
          plugins: { legend: { display: false } },
          scales: {
            x: { ticks: { maxTicksLimit: 7, color: "#8794a7", font: { size: 9 } }, grid: { display: false } },
            y: { suggestedMin: 0, suggestedMax: 100, ticks: { color: "#8794a7", font: { size: 9 } }, grid: { color: "#edf0f5" } }
          }
        }
      });
      el.humidityHistoryState.textContent = `${points.length} observations · last 14 days`;
    } catch (error) {
      el.humidityHistoryState.textContent = `History unavailable: ${error.message}`;
      throw error;
    }
  }

 
async function refreshIssues() {
  try {
    const rows = records(await fetchJSON(API.issues));
    const open = rows.filter(issue => !/closed|resolved/i.test(issue.status || ""));

    el.alertCount.textContent = `${open.length} open issue${open.length === 1 ? "" : "s"}`;
    el.issuesState.textContent = open.length
      ? "Prioritise the underlying cause, then resolve the issue."
      : "No open SCO issues.";

    el.issueList.replaceChildren();

    if (!open.length) {
      el.issueList.innerHTML = '<div class="empty-list">No active issues returned by SCO.</div>';
    } else {
      open.forEach(issue => {
        const item = document.createElement("article");
        item.className = "issue-item";

        const main = document.createElement("div");
        main.className = "issue-main";

        const title = document.createElement("div");
        title.className = "issue-title";
        title.textContent = issue.triggerObjectId === "CriticalWarehouseHumidity"
          ? "Critical warehouse humidity"
          : (issue.description || issue.triggerObjectId || "Supply chain issue");

        const meta = document.createElement("div");
        meta.className = "issue-meta";

        const severity = String(issue.severity || "medium").toLowerCase();
        meta.innerHTML = `<span class="severity ${["critical", "high", "medium", "low"].includes(severity) ? severity : "medium"}">${escapeHTML(severity)}</span>`;

        meta.append(document.createTextNode(
          `${issue.impactedObjectType || "Object"} · ${issue.impactedObjectId || issue.uid || "SCO issue"} · ${issue.status || "Open"}`
        ));

        main.append(title, meta);

        // Display the description stored in SC_Data.Issue.
        if (issue.description && issue.description.trim()) {
          const description = document.createElement("p");
          description.className = "issue-description";
          description.textContent = issue.description;
          main.appendChild(description);
        }

        item.appendChild(main);

        const uid = issue.uid || issue.ID;

        if (uid) {
          const button = document.createElement("button");
          button.className = "small-action";
          button.type = "button";
          button.textContent = "Resolve";
          button.addEventListener("click", () => closeSCOIssue(uid, button));
          item.appendChild(button);
        }

        el.issueList.appendChild(item);
      });
    }

    updateDecision({ issueCount: open.length });
  } catch (error) {
    el.issuesState.textContent = `Could not load SCO issues: ${error.message}`;
    el.issuesState.classList.add("error-text");
    throw error;
  }
}

  async function closeSCOIssue(uid, button) {
    if (!window.confirm("Mark this SCO issue as resolved?")) return;
    button.disabled = true;
    try {
      await fetchJSON(`${API.issues}/${encodeURIComponent(uid)}/close`, { method: "POST" });
      await refreshIssues();
    } catch (error) {
      window.alert(`Could not resolve issue: ${error.message}`);
      button.disabled = false;
    }
  }

  async function refreshSupplierPerformance() {
    try {
      const data = await fetchJSON(API.supplierPerformance);
      if (!Array.isArray(data.suppliers)) throw new Error("Supplier performance data is unavailable.");

      const overallRate = Number(data.overallOnTimePercentage);
      const onTime = Number(data.onTimeShipments);
      const delivered = Number(data.deliveredShipments);
      const target = Number(data.targetPercentage) || SUPPLIER_ALERT_THRESHOLD;

      el.supplierOverallRate.innerHTML = Number.isFinite(overallRate)
        ? `${overallRate.toFixed(2)}<small>%</small>`
        : "--";
      el.supplierDeliveryCount.textContent =
        `${onTime.toLocaleString()} of ${delivered.toLocaleString()} delivered shipments on time · Target ${target}%`;

      const suppliers = [...data.suppliers].sort(
        (a, b) => Number(a.onTimePercentage) - Number(b.onTimePercentage)
      );
      el.supplierAlertList.replaceChildren();

      if (!suppliers.length) {
        el.supplierPerformanceState.textContent = "No supplier shipment data available.";
        return;
      }

      suppliers.forEach(supplier => {
        const onTimeCount = Number(supplier.onTimeShipments) || 0;
        const deliveredCount = Number(supplier.deliveredShipments) || 0;
        const late = Number(supplier.lateShipments) || 0;
        const undelivered = Number(supplier.undeliveredShipments) || 0;
        const percentage = Number(supplier.onTimePercentage) || 0;
        const onTarget = percentage >= target;

        const row = document.createElement("article");
        row.className = "supplier-performance-item";
        const header = document.createElement("div");
        header.className = "supplier-performance-header";
        const name = document.createElement("strong");
        name.className = "supplier-performance-name";
        name.textContent = supplier.supplierName || supplier.supplierId;
        const rate = document.createElement("strong");
        rate.className = `supplier-rate${onTarget ? " on-target" : ""}`;
        rate.textContent = `${percentage.toFixed(2)}%`;
        header.append(name, rate);

        const rateLabel = document.createElement("div");
        rateLabel.className = "supplier-rate-label";
        rateLabel.textContent = onTarget ? "At or above target" : `Below ${target}% target`;

        const track = document.createElement("div");
        track.className = "supplier-progress-track";
        const bar = document.createElement("div");
        bar.className = `supplier-progress-bar${onTarget ? " on-target" : ""}`;
        bar.style.width = `${Math.min(100, Math.max(0, percentage))}%`;
        track.appendChild(bar);

        const metrics = document.createElement("div");
        metrics.className = "supplier-shipment-metrics";
        [
          ["On time", `${onTimeCount.toLocaleString()} / ${deliveredCount.toLocaleString()}`],
          ["Late", late.toLocaleString()],
          ["Undelivered", undelivered.toLocaleString()]
        ].forEach(([label, value]) => {
          const metric = document.createElement("div");
          metric.className = "supplier-metric";
          const caption = document.createElement("span");
          caption.textContent = label;
          const amount = document.createElement("strong");
          amount.textContent = value;
          metric.append(caption, amount);
          metrics.appendChild(metric);
        });
        row.append(header, rateLabel, track, metrics);
        el.supplierAlertList.appendChild(row);
      });

      el.supplierPerformanceState.textContent =
        `${suppliers.length} suppliers · Sorted from lowest to highest on-time rate`;
      updateDecision({ supplierRate: overallRate, supplierTarget: target });
    } catch (error) {
      el.supplierPerformanceState.textContent = `Unable to load supplier performance: ${error.message}`;
      el.supplierOverallRate.innerHTML = "--<small>%</small>";
      el.supplierDeliveryCount.textContent = "Supplier KPI unavailable";
      throw error;
    }
  }

  async function refreshRevenue() {
    try {
      const data = await fetchJSON(API.revenue);
      const revenue = Number(data?.values?.[0]?.value);
      if (!Number.isFinite(revenue)) throw new Error("Invalid revenue value");
      el.revenueValue.textContent = new Intl.NumberFormat("en-US", {
        style: "currency", currency: "USD", minimumFractionDigits: 2, maximumFractionDigits: 2
      }).format(revenue);
      el.revenueNote.textContent = "Total sales order value";
    } catch (error) {
      el.revenueValue.textContent = "Unavailable";
      el.revenueNote.textContent = "Unable to load revenue";
      throw error;
    }
  }

  function updateDecision(data = {}) {
    Object.assign(decisionState, data);
    const issueCount = decisionState.issueCount;
    const humidityStatus = String(decisionState.humidityStatus || "").toUpperCase();
    const supplierRate = Number(decisionState.supplierRate);
    const supplierTarget = Number(decisionState.supplierTarget) || SUPPLIER_ALERT_THRESHOLD;

    if (humidityStatus.includes("CRIT")) {
      el.decisionTitle.textContent = "Check the warehouse humidity alert";
      el.decisionSummaryText.textContent =
        "Investigate the warehouse conditions and confirm the humidity has returned to its safe operating range before resolving the SCO issue.";
    } else if (Number.isFinite(issueCount) && issueCount > 0) {
      el.decisionTitle.textContent = `${issueCount} open issue${issueCount === 1 ? "" : "s"} need review`;
      el.decisionSummaryText.textContent =
        "Review the issue details, address the underlying cause, then use Resolve to close the SCO issue.";
    } else if (Number.isFinite(supplierRate) && supplierRate < supplierTarget) {
      el.decisionTitle.textContent = "Follow up on supplier delivery performance";
      el.decisionSummaryText.textContent =
        `Overall on-time delivery is ${supplierRate.toFixed(2)}%, below the ${supplierTarget}% target. Start with the lowest-performing suppliers below.`;
    } else {
      el.decisionTitle.textContent = "Operations are ready for review";
      el.decisionSummaryText.textContent =
        "No urgent issue is currently reported. Review supplier delivery and inventory recommendations for improvement opportunities.";
    }
  }

  async function searchNextLot(productId = "", searchMode = "product") {
    const date = el.nextLotAsOf?.value || todayISO();
    const button = searchMode === "product" ? el.findNextExpiryButton : el.findByDateButton;
    if (button) button.disabled = true;
    el.nextLotState.textContent = searchMode === "product"
      ? `Searching for eligible lots for ${productId}…`
      : "Searching all products from the selected date…";

    try {
      const query = `?asOf=${encodeURIComponent(date)}`;
      const url = productId
        ? `${API.nextLot}/${encodeURIComponent(productId)}${query}`
        : `${API.nextLot}${query}`;
      const data = await fetchJSON(url);
      renderNextLot(data);
      el.nextLotState.textContent = "Eligible lot found.";
      el.nextLotState.classList.remove("error-text");
    } catch (error) {
      el.nextLotState.textContent = `No eligible result: ${error.message}`;
      el.nextLotState.classList.add("error-text");
      el.nextLotResult.innerHTML = `<div class="empty-state"><strong>No eligible lot found</strong><span>${escapeHTML(error.message)}</span></div>`;
      el.nextLotSummary.textContent = "No eligible lot";
      el.nextLotSummaryNote.textContent = "Try another product or date";
    } finally {
      if (button) button.disabled = false;
    }
  }

  function getStockTone(status, recommendation) {
    const value = `${status || ""} ${recommendation || ""}`.toUpperCase();
    if (/OVERSTOCK|OVER STOCK|EXCESS STOCK|SURPLUS/.test(value)) return "overstock";
    if (/LOW STOCK|UNDERSTOCK|SHORTAGE|INSUFFICIENT STOCK/.test(value)) return "low";
    return "normal";
  }

  function renderNextLot(data) {
    const lot = data.lot || {};
    const stock = data.stock || {};
    const product = data.productId || data.productName || "--";
    const location = lot.locationId || "--";
    const status = stock.status || "Eligible";
    const recommendation = stock.recommendation || stock.message ||
      "Eligible for review based on the configured ship-window rule.";
    const tone = getStockTone(status, recommendation);
    const pillTone = { low: "warning", normal: "normal", overstock: "critical" }[tone];

    el.nextLotSummary.textContent = `${product} · ${location}`;
    el.nextLotSummaryNote.textContent = `${lot.daysUntilExpiry ?? "--"} days to expiry`;

    const metrics = [
      ["Lot number", lot.lotNumber || "--"],
      ["Available quantity", `${lot.availableQuantity ?? "--"} ${lot.unit || ""}`.trim()],
      ["Expiry date", lot.expirationDate || "--"],
      ["Days until expiry", lot.daysUntilExpiry ?? "--"],
      ["On-hand units", stock.onHandUnits ?? "--"],
      ["Shippable units", stock.shippableUnits ?? "--"]
    ];

    const card = document.createElement("div");
    card.className = `lot-card stock-${tone}`;
    const header = document.createElement("div");
    header.className = "lot-card-header";
    const identity = document.createElement("div");
    const heading = document.createElement("h3");
    heading.textContent = data.productName || product;
    const sub = document.createElement("p");
    sub.textContent = `${product} · Warehouse ${location}`;
    identity.append(heading, sub);
    const pill = document.createElement("span");
    pill.className = `status-pill ${pillTone}`;
    pill.textContent = status;
    header.append(identity, pill);

    const grid = document.createElement("div");
    grid.className = "lot-metrics";
    metrics.forEach(([label, value]) => {
      const metric = document.createElement("div");
      metric.className = "lot-metric";
      const caption = document.createElement("span");
      caption.textContent = label;
      const amount = document.createElement("strong");
      amount.textContent = value;
      metric.append(caption, amount);
      grid.appendChild(metric);
    });

    const note = document.createElement("div");
    note.className = `lot-recommendation stock-recommendation-${tone}`;
    note.textContent = recommendation;
    card.append(header, grid, note);
    el.nextLotResult.replaceChildren(card);
  }

  document.addEventListener("DOMContentLoaded", initialize);
})();
