let WebSocketServer = null;
let WebSocket = null;
try {
  const wsPkg = require('ws');
  WebSocketServer = wsPkg.WebSocketServer;
  WebSocket = wsPkg.WebSocket;
} catch (e) {
  // ws belum diinstall
}

class WebSocketService {
  constructor() {
    this.wss = null;
    this.clients = new Set();
  }

  init(server) {
    if (!WebSocketServer) {
      console.log('ℹ️  Modul ws belum terpasang. Real-time broadcast aktif dalam mode simulasi internal.');
      return;
    }
    this.wss = new WebSocketServer({ server, path: '/ws' });

    this.wss.on('connection', (ws, req) => {
      this.clients.add(ws);
      const ip = req.socket.remoteAddress;
      console.log(`🔌 WebSocket Client terhubung [IP: ${ip}]. Total klien: ${this.clients.size}`);

      // Kirim pesan sambutan
      ws.send(JSON.stringify({
        event: 'connected',
        data: {
          message: 'Terhubung ke EcoBin UIM Realtime Stream Gateway',
          timestamp: new Date().toISOString()
        }
      }));

      ws.on('message', (message) => {
        try {
          const parsed = JSON.parse(message);
          this.handleClientMessage(ws, parsed);
        } catch (e) {
          // Keepalive ping atau non-JSON
        }
      });

      ws.on('close', () => {
        this.clients.delete(ws);
        console.log(`🔌 WebSocket Client terputus. Sisa klien: ${this.clients.size}`);
      });

      ws.on('error', (err) => {
        console.error('WebSocket client error:', err.message);
        this.clients.delete(ws);
      });
    });
  }

  handleClientMessage(ws, msg) {
    if (msg.type === 'ping') {
      ws.send(JSON.stringify({ type: 'pong', timestamp: new Date().toISOString() }));
    }
  }

  /**
   * Menyiarkan event ke seluruh klien aktif (Flutter app, Web Admin Dashboard)
   * @param {string} event
   * @param {any} data
   */
  broadcast(event, data) {
    if (!this.wss) return;

    const payload = JSON.stringify({
      event,
      data,
      timestamp: new Date().toISOString()
    });

    for (const client of this.clients) {
      if (client.readyState === WebSocket.OPEN) {
        try {
          client.send(payload);
        } catch (err) {
          console.error('Error broadcasting to client:', err.message);
        }
      }
    }
  }
}

const webSocketService = new WebSocketService();
module.exports = webSocketService;
