const mongoose = require('mongoose');

const reportSchema = mongoose.Schema(
    {
        managedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'Admin', required: true, index: true },
        reporterId: { type: mongoose.Schema.Types.ObjectId, required: true },
        reportedUserId: { type: mongoose.Schema.Types.ObjectId, required: true },
        conversationId: { type: mongoose.Schema.Types.ObjectId },
        messageId: { type: mongoose.Schema.Types.ObjectId },
        messageBody: { type: String, default: '' },
        reason: { type: String, required: true },
        details: { type: String, default: '' },
        status: { type: String, enum: ['open', 'dismissed', 'removed'], default: 'open' },
        resolvedAt: { type: Date },
    },
    { timestamps: true }
);

module.exports = mongoose.model('Report', reportSchema);
