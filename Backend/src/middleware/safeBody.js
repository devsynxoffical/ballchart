/** Refuses database operators in request bodies. */
const hasOperator = (node, depth = 0) => {
    if (!node || typeof node !== 'object' || depth > 40) return depth > 40;
    if (Array.isArray(node)) return node.some((n) => hasOperator(n, depth + 1));
    return Object.keys(node).some((k) => k.startsWith('$') || k === '__proto__' || hasOperator(node[k], depth + 1));
};

module.exports = (req, res, next) => {
    if (hasOperator(req.body)) {
        res.status(400);
        return next(new Error('Invalid request'));
    }
    return next();
};
