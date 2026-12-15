const { useState, useRef, useEffect, useCallback } = React;

/* ─── Lucide helper ─────────────────────────────────────────────── */
const Icon = ({ name, size = 20, style = {}, className = '' }) => {
  const ref = useRef(null);

  useEffect(() => {
    const el = ref.current;
    if (!el || !window.lucide) return;
    // Clear and inject a fresh data-lucide marker, then call createIcons
    el.innerHTML = `<i data-lucide="${name}" style="width:${size}px;height:${size}px;display:inline-flex"></i>`;
    try { lucide.createIcons({ nameAttr: 'data-lucide', attrs: { width: size, height: size }, nodes: Array.from(el.querySelectorAll('[data-lucide]')) }); } catch(e) {}
    // Ensure the SVG inside inherits currentColor
    const svg = el.querySelector('svg');
    if (svg) { svg.style.width = size + 'px'; svg.style.height = size + 'px'; svg.setAttribute('stroke', 'currentColor'); }
  }, [name, size]);

  return (
    <span
      ref={ref}
      className={className}
      style={{ display: 'inline-flex', alignItems: 'center', justifyContent: 'center', width: size, height: size, flexShrink: 0, ...style }}
    />
  );
};

/* ─── Tool Definitions ──────────────────────────────────────────── */
const TOOLS = [
  {
    id: "pdf-to-image",
    cls: "tool-card-1",
    icon: "file-image",
    title: "PDF → Image",
    desc: "Extract every page as a crisp, high-resolution PNG or JPG file.",
    formats: ["PNG", "JPG", "WEBP"],
    accept: ".pdf",
    hint: "Upload a PDF file",
    outputLabel: "Image format",
  },
  {
    id: "image-to-pdf",
    cls: "tool-card-2",
    icon: "images",
    title: "Images → PDF",
    desc: "Combine multiple JPG or PNG images into one polished PDF document.",
    formats: ["PDF"],
    accept: ".jpg,.jpeg,.png,.webp",
    hint: "Upload one or more images",
    outputLabel: "Output",
    multi: true,
  },
  {
    id: "pdf-to-other",
    cls: "tool-card-3",
    icon: "file-text",
    title: "PDF → Document",
    desc: "Convert PDFs to editable Word, Excel spreadsheets, or plain text.",
    formats: ["DOCX", "XLSX", "TXT"],
    accept: ".pdf",
    hint: "Upload a PDF file",
    outputLabel: "Export format",
  },
];

/* ─── Utility ───────────────────────────────────────────────────── */
const fmtBytes = (b) => {
  if (!b) return "";
  if (b < 1024) return `${b} B`;
  if (b < 1048576) return `${(b / 1024).toFixed(1)} KB`;
  return `${(b / 1048576).toFixed(2)} MB`;
};

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

/* ─── Step Dots ─────────────────────────────────────────────────── */
const StepDots = ({ step }) => (
  <div className="step-row" style={{ justifyContent: "center" }}>
    {[0, 1, 2].map((i) => (
      <div
        key={i}
        className={`step-dot ${i < step ? "done" : ""} ${i === step ? "active" : ""}`}
      />
    ))}
  </div>
);

/* ─── Upload Zone ───────────────────────────────────────────────── */
const UploadZone = ({ tool, files, onFiles }) => {
  const [dragging, setDragging] = useState(false);
  const inputRef = useRef(null);

  const handleDrop = (e) => {
    e.preventDefault();
    setDragging(false);
    const dropped = Array.from(e.dataTransfer.files);
    if (dropped.length) onFiles(tool.multi ? dropped : [dropped[0]]);
  };

  const handleChange = (e) => {
    const picked = Array.from(e.target.files);
    if (picked.length) onFiles(tool.multi ? picked : [picked[0]]);
    e.target.value = "";
  };

  return (
    <div className="upload-zone-wrapper fade-up fade-up-d1">
      {/* Drop zone */}
      <div
        className={`upload-zone ${dragging ? "drag-over" : ""}`}
        onClick={() => inputRef.current?.click()}
        onDragOver={(e) => {
          e.preventDefault();
          setDragging(true);
        }}
        onDragLeave={() => setDragging(false)}
        onDrop={handleDrop}
      >
        <div className="upload-icon-wrap">
          <Icon name="upload-cloud" size={36} />
        </div>
        <div className="upload-title">
          {dragging ? "Drop it here!" : "Drag & Drop your file"}
        </div>
        <div className="upload-hint">
          or <span>click to browse</span> — {tool.hint}
        </div>
        <div className="file-types">
          {tool.accept.split(",").map((a) => (
            <span key={a} className="file-type-tag">
              {a.replace(".", "").toUpperCase()}
            </span>
          ))}
          {tool.multi && <span className="file-type-tag">Multiple files</span>}
        </div>
        <input
          ref={inputRef}
          type="file"
          accept={tool.accept}
          multiple={!!tool.multi}
          style={{ display: "none" }}
          onChange={handleChange}
        />
      </div>

      {/* Selected files */}
      {files.length > 0 && (
        <div
          style={{
            display: "flex",
            flexDirection: "column",
            gap: 8,
            marginTop: 12,
          }}
        >
          {files.map((f, i) => (
            <div key={i} className="file-selected-info fade-up">
              <div className="file-icon-sm">
                <Icon
                  name={f.type.startsWith("image") ? "image" : "file"}
                  size={22}
                />
              </div>
              <div>
                <div className="file-name">{f.name}</div>
                <div className="file-size">{fmtBytes(f.size)}</div>
              </div>
              <button
                className="file-remove"
                onClick={() => onFiles(files.filter((_, idx) => idx !== i))}
              >
                <Icon name="x" size={16} />
              </button>
            </div>
          ))}
        </div>
      )}
    </div>
  );
};

/* ─── Tool Card ─────────────────────────────────────────────────── */
const ToolCard = ({ tool, selected, onSelect }) => (
  <div
    className={`tool-card ${tool.cls} ${selected ? "selected" : ""}`}
    onClick={() => onSelect(tool)}
    id={`tool-${tool.id}`}
  >
    <div className="selected-badge">
      <Icon name="check" size={12} />
    </div>
    <div className="tool-icon-wrap">
      <Icon name={tool.icon} size={26} />
    </div>
    <div className="tool-title">{tool.title}</div>
    <div className="tool-desc">{tool.desc}</div>
  </div>
);

/* ─── Loading View ──────────────────────────────────────────────── */
const LoadingView = ({ tool, format }) => {
  const messages = [
    "Initialising engine…",
    "Parsing document…",
    "Processing pages…",
    "Optimising output…",
    "Finalising…",
  ];
  const [msgIdx, setMsgIdx] = useState(0);

  useEffect(() => {
    const id = setInterval(
      () => setMsgIdx((p) => Math.min(p + 1, messages.length - 1)),
      500,
    );
    return () => clearInterval(id);
  }, []);

  return (
    <div
      className="glass-card fade-up"
      style={{ width: "100%", maxWidth: 480 }}
    >
      <div className="loading-wrap">
        <div className="loading-ring" />
        <div>
          <div className="loading-text">{messages[msgIdx]}</div>
          <div
            className="loading-sub"
            style={{ textAlign: "center", marginTop: 4 }}
          >
            {tool.title} → {format}
          </div>
        </div>
        <div className="progress-track">
          <div className="progress-fill" style={{ "--progress-dur": "2.8s" }} />
        </div>
      </div>
    </div>
  );
};

/* ─── Success View ───────────────────────────────────────────────── */
const SuccessView = ({ tool, format, files, onReset }) => (
  <div className="glass-card success-card">
    <div className="success-icon-wrap">
      <Icon name="check-circle-2" size={32} />
    </div>
    <div className="success-title">Conversion Complete! 🎉</div>
    <div className="success-desc">
      Your {files.length > 1 ? `${files.length} files` : `"${files[0]?.name}"`}{" "}
      {tool.id === "image-to-pdf"
        ? "have been merged into a PDF"
        : `have been converted to ${format}`}
      .
    </div>
    <div className="success-actions">
      <button
        className="btn-download"
        id="download-btn"
        onClick={() => {
          /* In a real app, trigger actual file download here */
          alert(
            "✅ In a real deployment, your converted file would download here. Connect a backend (e.g. pdf-lib, pdfjs, or a cloud API) to enable actual conversions.",
          );
        }}
      >
        <Icon name="download" size={18} />
        Download {format} File{files.length > 1 ? "s" : ""}
      </button>
      <button className="btn-ghost" onClick={onReset}>
        <Icon name="refresh-ccw" size={16} />
        Convert Another
      </button>
    </div>
  </div>
);

/* ─── Main App ───────────────────────────────────────────────────── */
const App = () => {
  const [selectedTool, setSelectedTool] = useState(null);
  const [files, setFiles] = useState([]);
  const [format, setFormat] = useState(null);
  const [phase, setPhase] = useState("idle"); // idle | converting | done

  // Pick default format when tool changes
  useEffect(() => {
    if (selectedTool) setFormat(selectedTool.formats[0]);
    setFiles([]);
    setPhase("idle");
  }, [selectedTool?.id]);

  const handleConvert = useCallback(async () => {
    setPhase("converting");
    await sleep(3000); // simulate backend work
    setPhase("done");
  }, []);

  const handleReset = () => {
    setPhase("idle");
    setFiles([]);
    setSelectedTool(null);
    setFormat(null);
  };

  const canConvert =
    files.length > 0 && selectedTool && format && phase === "idle";

  /* step: 0=pick tool, 1=upload, 2=convert */
  const step = !selectedTool ? 0 : files.length === 0 ? 1 : 2;

  return (
    <>
      {/* Animated background blobs */}
      <div className="bg-mesh" aria-hidden>
        <div className="blob blob-1" />
        <div className="blob blob-2" />
        <div className="blob blob-3" />
        <div className="blob blob-4" />
      </div>

      <div className="app-shell">
        {/* ── Header ── */}
        <header>
          <div className="logo-icon">
            <Icon name="wind" size={24} />
          </div>
          <div>
            <div className="brand-name">AeroConvert</div>
            <div className="brand-tag">Document Conversion Suite</div>
          </div>
        </header>

        {/* ── Hero text ── */}
        <div
          className="fade-up"
          style={{ textAlign: "center", marginBottom: 12 }}
        >
          <h1 className="section-title">
            Convert Any Document,
            <br />
            Instantly.
          </h1>
          <p className="section-sub">
            Choose a conversion tool, drop your file, and get the output you
            need — all in seconds.
          </p>
        </div>

        {/* ── Step dots ── */}
        <StepDots step={step} />

        {/* ── Tool Grid ── */}
        <div
          style={{ marginBottom: 8, textAlign: "center" }}
          className="fade-up fade-up-d1"
        >
          <div className="tools-label">① Select Conversion Tool</div>
        </div>
        <div className="tools-grid fade-up fade-up-d2">
          {TOOLS.map((tool) => (
            <ToolCard
              key={tool.id}
              tool={tool}
              selected={selectedTool?.id === tool.id}
              onSelect={setSelectedTool}
            />
          ))}
        </div>

        {/* ── Upload Zone (shown once tool selected) ── */}
        {selectedTool && phase === "idle" && (
          <>
            <div className="divider" />
            <div
              style={{ marginBottom: 12, textAlign: "center" }}
              className="fade-up"
            >
              <div className="tools-label">
                ② Upload Your File{selectedTool.multi ? "s" : ""}
              </div>
            </div>
            <UploadZone tool={selectedTool} files={files} onFiles={setFiles} />

            {/* Format picker */}
            {files.length > 0 && selectedTool.formats.length > 1 && (
              <div style={{ width: "100%", maxWidth: 680 }} className="fade-up">
                <div
                  className="tools-label"
                  style={{ textAlign: "left", marginBottom: 10 }}
                >
                  {selectedTool.outputLabel}
                </div>
                <div className="format-picker">
                  {selectedTool.formats.map((f) => (
                    <div
                      key={f}
                      className={`format-chip ${format === f ? "active" : ""}`}
                      onClick={() => setFormat(f)}
                      id={`fmt-${f}`}
                    >
                      .{f.toLowerCase()}
                    </div>
                  ))}
                </div>
              </div>
            )}

            {/* Convert button */}
            {files.length > 0 && (
              <div className="action-area fade-up">
                <div className="tools-label">③ Convert</div>
                <button
                  id="convert-btn"
                  className="btn-primary"
                  onClick={handleConvert}
                  disabled={!canConvert}
                >
                  <Icon name="zap" size={18} />
                  Convert Now — {format}
                </button>
                <div className="notice">
                  <Icon name="info" size={16} />
                  <span>
                    <strong>Demo mode:</strong> This UI showcases the full
                    conversion experience. Connect a PDF processing backend
                    (pdf-lib, pdfjs-dist, Cloudmersive API, etc.) to enable real
                    file output.
                  </span>
                </div>
              </div>
            )}
          </>
        )}

        {/* ── Loading ── */}
        {phase === "converting" && (
          <div
            style={{
              width: "100%",
              display: "flex",
              justifyContent: "center",
              padding: "20px 0",
            }}
          >
            <LoadingView tool={selectedTool} format={format} />
          </div>
        )}

        {/* ── Success / Download ── */}
        {phase === "done" && (
          <div
            style={{
              width: "100%",
              display: "flex",
              justifyContent: "center",
              padding: "20px 0",
            }}
          >
            <SuccessView
              tool={selectedTool}
              format={format}
              files={files}
              onReset={handleReset}
            />
          </div>
        )}
      </div>
    </>
  );
};

/* ─── Mount ──────────────────────────────────────────────────────── */
const root = ReactDOM.createRoot(document.getElementById("app"));
root.render(<App />);
