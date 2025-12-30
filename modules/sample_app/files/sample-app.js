const fs = require('fs');
const http = require('http');
const port = 3005;
let totalRequests = 0, errorRequests = 0;

const logToFile = (msg) => {
  fs.appendFileSync('/opt/splunk/var/log/sample-app.log', msg + '\n');
};

const requestHandler = (req, res) => {
  totalRequests++;
  const log = `${new Date().toISOString()} ${req.method} ${req.url} UA=${req.headers['user-agent']}`;
  console.log(log);
  logToFile(log);
  
  if (req.url === '/health') {
    res.writeHead(200, {'Content-Type': 'application/json'});
    res.end(JSON.stringify({status: 'ok'}));
  } else if (req.url === '/error') {
    errorRequests++;
    const err = `${new Date().toISOString()} ERROR: Simulated error on ${req.url}`;
    console.error(err);
    logToFile(err);
    res.writeHead(500, {'Content-Type': 'application/json'});
    res.end(JSON.stringify({error: 'Simulated app error'}));
  } else if (req.url === '/metrics') {
    res.writeHead(200, {'Content-Type': 'text/plain'});
    res.end(`# HELP sampleapp_requests_total Total HTTP requests\n` +
            `# TYPE sampleapp_requests_total counter\n` +
            `sampleapp_requests_total ${totalRequests}\n` +
            `# HELP sampleapp_error_requests_total Total HTTP error requests\n` +
            `# TYPE sampleapp_error_requests_total counter\n` +
            `sampleapp_error_requests_total ${errorRequests}\n`);
  } else {
    res.writeHead(200, {'Content-Type': 'text/plain'});
    res.end('Hello from sample app\n');
  }
};

const server = http.createServer(requestHandler);
server.listen(port, () => {
  const msg = `Sample app listening on port ${port}`;
  console.log(msg);
  logToFile(msg);
});
