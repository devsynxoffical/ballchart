const mongoose = require('mongoose');

const blockSchema = mongoose.Schema(
    {
        blockerId: { type: mongoose.Schema.Types.ObjectId, required: true },
        blockedId: { type: mongoose.Schema.Types.ObjectId, required: true },
    },
    { timestamps: true }
);

blockSchema.index({ blockerId: 1, blockedId: 1 }, { unique: true });

module.exports = mongoose.model('Block', blockSchema);
