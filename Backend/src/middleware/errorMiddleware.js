const notFound = (req, res, next) => {
    const error = new Error(`Not Found - ${req.originalUrl}`);
    res.status(404);
    next(error);
};

const errorHandler = (err, req, res, next) => {
    let statusCode = res.statusCode === 200 ? (err.statusCode || 500) : res.statusCode;
    let message = err.message;

    if (err.name === 'CastError') {
        statusCode = 404;
        message = 'Not found';
    } else if (err.code === 11000) {
        const field = Object.keys(err.keyPattern || {})[0];
        statusCode = 400;
        message = field === 'name' ? 'That team name is already taken' : `That ${field || 'value'} is already in use`;
    } else if (err.code === 'LIMIT_FILE_SIZE') {
        statusCode = 413;
        message = 'That file is too large. The limit is 12 MB.';
    } else if (statusCode >= 500) {
        console.error(err);
        if (statusCode === 500) message = 'Something went wrong. Please try again.';
    }

    res.status(statusCode).json({
        message,
        stack: process.env.NODE_ENV === 'development' ? err.stack : null,
    });
};

module.exports = { notFound, errorHandler };
