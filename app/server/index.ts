// Menjalankan mock BE sebagai server tersendiri:  npm run mock  ->  http://localhost:3001/api
// (Saat `npm run dev`, mock BE sudah otomatis aktif lewat plugin Vite, jadi file ini opsional.)
import http from "node:http";
import { createMockHandler } from "./mockApi";

const handler = createMockHandler();
const PORT = process.env.PORT ?? 3001;

http
  .createServer((req, res) => {
    const url = req.url ?? "";
    if (!url.startsWith("/api")) {
      res.writeHead(404);
      return res.end();
    }
    req.url = url.slice(4) || "/"; // buang prefix /api
    handler(req, res);
  })
  .listen(PORT, () => console.log(`Mock BE koperasi: http://localhost:${PORT}/api`));
