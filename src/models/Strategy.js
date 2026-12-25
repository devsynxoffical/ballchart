const mongoose = require('mongoose');

const strategySchema = mongoose.Schema(
    {
        managedBy: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Admin',
            required: true,
        },
        createdBy: {
            type: mongoose.Schema.Types.ObjectId,
            required: true,
        },
        createdByRole: {
            type: String,
            enum: ['admin', 'head_coach', 'coach', 'assistant_coach', 'custom'],
            required: true,
        },
        title: {
            type: String,
            required: [true, 'Please add a strategy title'],
            trim: true,
        },
        category: {
            type: String,
            enum: ['offense', 'defense', 'transition', 'inbound', 'press', 'drills', 'general'],
            default: 'general',
        },
        sourceType: {
            type: String,
            enum: ['text', 'voice'],
            default: 'text',
        },
        sourceText: {
            type: String,
            default: '',
            trim: true,
        },
        videoUrl: {
            type: String,
            default: '',
            trim: true,
        },
        thumbnailUrl: {
            type: String,
            default: '',
            trim: true,
        },
        metadata: {
            type: mongoose.Schema.Types.Mixed,
            default: {},
        },
        tags: [{ type: String }],
        viewCount: {
            type: Number,
            default: 0,
        },
        likedBy: [{ type: mongoose.Schema.Types.ObjectId }],
        revisionState: {
            type: String,
            enum: ['draft', 'published', 'archived'],
            default: 'draft',
        },
    },
    {
        timestamps: true,
    }
);

module.exports = mongoose.model('Strategy', strategySchema);
