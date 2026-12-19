const fs = require("node:fs");
const path = require("node:path");
const sources = [
  [
    "Excavators",
    20296265,
    "Robert So",
    "https://www.pexels.com/photo/excavator-at-construction-site-20296265/",
  ],
  [
    "Concrete Mixers",
    29735764,
    "Rodolfo Gaion",
    "https://www.pexels.com/photo/black-and-white-concrete-mixer-on-construction-site-29735764/",
  ],
  [
    "Drills",
    4981794,
    "Antoni Shkraba",
    "https://www.pexels.com/photo/a-man-using-power-tool-4981794/",
  ],
  [
    "Cranes",
    20873551,
    "Destiny Photography",
    "https://www.pexels.com/photo/crane-on-construction-field-20873551/",
  ],
];
(async () => {
  const results = [];
  for (const [category, id, author, source] of sources) {
    const url = `https://images.pexels.com/photos/${id}/pexels-photo-${id}.jpeg`;
    const r = await fetch(url, { signal: AbortSignal.timeout(20000) });
    const bytes = new Uint8Array(await r.arrayBuffer());
    const valid =
      r.ok &&
      r.headers.get("content-type")?.startsWith("image/") &&
      bytes[0] === 255 &&
      bytes[1] === 216;
    if (!valid) throw Error(`Invalid image: ${category} (${r.status})`);
    results.push({
      category,
      url,
      source,
      author,
      status: r.status,
      contentType: r.headers.get("content-type"),
      bytes: bytes.length,
      verifiedAt: new Date().toISOString(),
    });
    console.log(
      `${category}: HTTP ${r.status}, ${bytes.length} bytes, JPEG verified`,
    );
  }
  fs.mkdirSync(path.resolve(__dirname, "../docs"), { recursive: true });
  fs.writeFileSync(
    path.resolve(__dirname, "../docs/image-verification.json"),
    JSON.stringify(results, null, 2) + "\n",
  );
})().catch((e) => {
  console.error(e.message);
  process.exitCode = 1;
});
