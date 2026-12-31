// Offline guard preloaded into every child Node process when MARMOT_OFFLINE=1
// (scripts/hermetic.py adds NODE_OPTIONS=--require <this file>). Denies non-loopback
// socket connections and DNS resolution fail-closed; loopback stays available for
// local tool servers.
'use strict';

if (process.env.MARMOT_OFFLINE === '1') {
  const net = require('net');
  const dns = require('dns');

  const offlineError = (message) => {
    const err = new Error(message || 'network access is disabled in offline verification mode');
    err.code = 'EOFFLINE';
    return err;
  };

  const isLoopbackHost = (host) => {
    if (host === undefined || host === null || host === '') return true;
    const h = String(host).toLowerCase();
    return h === 'localhost' || h === '::1' || h === '[::1]' || /^127(?:\.\d{1,3}){3}$/.test(h);
  };

  const hostFromConnectArgs = (args) => {
    let a = args;
    if (Array.isArray(a[0])) a = a[0]; // Node internals pass [normalizedOptions, cb]
    const first = a[0];
    if (first && typeof first === 'object') {
      if (first.path) return null; // Unix-domain socket, not network
      return first.host;
    }
    if (typeof first === 'string' && !/^\d+$/.test(first)) return null; // path
    return typeof a[1] === 'string' ? a[1] : undefined;
  };

  const origConnect = net.Socket.prototype.connect;
  net.Socket.prototype.connect = function (...args) {
    const host = hostFromConnectArgs(args);
    if (host !== null && !isLoopbackHost(host)) {
      throw offlineError();
    }
    return origConnect.apply(this, args);
  };

  const guardLookup = (hostname, callback) => {
    if (!isLoopbackHost(hostname)) {
      const err = offlineError();
      if (typeof callback === 'function') {
        process.nextTick(() => callback(err));
        return true;
      }
      throw err;
    }
    return false;
  };

  const origLookup = dns.lookup;
  dns.lookup = function (hostname, options, callback) {
    if (typeof options === 'function') { callback = options; options = undefined; }
    if (guardLookup(hostname, callback)) return undefined;
    return origLookup.call(dns, hostname, options, callback);
  };
  for (const name of ['resolve', 'resolve4', 'resolve6', 'resolveAny', 'resolveCname', 'resolveMx', 'resolveTxt', 'lookupService']) {
    const orig = dns[name];
    if (typeof orig !== 'function') continue;
    dns[name] = function (hostname, ...rest) {
      const callback = rest.find((x) => typeof x === 'function');
      if (guardLookup(hostname, callback)) return undefined;
      return orig.call(dns, hostname, ...rest);
    };
  }
  if (dns.promises && typeof dns.promises.lookup === 'function') {
    const origP = dns.promises.lookup;
    dns.promises.lookup = function (hostname, options) {
      if (!isLoopbackHost(hostname)) return Promise.reject(offlineError());
      return origP.call(dns.promises, hostname, options);
    };
  }
}
