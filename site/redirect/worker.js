// Sends www.islaos.org and the old isla.aly.engineer to https://islaos.org with a 301, keeping the path and the query.

const HOME = 'https://islaos.org';

export default {
  fetch(request) {
    const url = new URL(request.url);
    return Response.redirect(HOME + url.pathname + url.search, 301);
  },
};
