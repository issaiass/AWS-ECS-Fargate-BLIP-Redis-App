'use client'

import { useState } from 'react'

export default function UploadForm() {
  const [image, setImage] = useState<File | null>(null)
  const [imagePreview, setImagePreview] = useState<string | null>(null)
  const [caption, setCaption] = useState('')
  const [prompt, setPrompt] = useState('')
  const [loading, setLoading] = useState(false)
  const [error, setError] = useState('')

  const handleFileChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0]
    if (file) {
      setImage(file)
      setImagePreview(URL.createObjectURL(file))
      setError('')
    }
  }

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!image) {
      setError('Please upload an image first')
      return
    }

    const formData = new FormData()
    formData.append('image', image)
    if (prompt) formData.append('prompt', prompt)

    setLoading(true)
    setCaption('')
    setError('')

    try {
      const res = await fetch('http://blip-load-balancer-1234567890.us-east-1.elb.amazonaws.com/caption', {
        method: 'POST',
        body: formData,
      })
      const data = await res.json()
      setCaption(data.caption || 'No caption returned.')
    } catch (err) {
      setError('Failed to generate caption. Please try again.')
    } finally {
      setLoading(false)
    }
  }

  return (
    <form onSubmit={handleSubmit} className="space-y-8">
      {/* Upload Section */}
      <div>
        <label className="block text-sm font-semibold text-gray-200 mb-3">
          Upload Image
        </label>
        <div className="upload-container">
          <input
            type="file"
            accept="image/*"
            onChange={handleFileChange}
            className="hidden"
            id="file-input"
          />
          <label htmlFor="file-input" className="cursor-pointer block">
            <div className="text-4xl mb-3">📸</div>
            <p className="text-white font-semibold mb-1">
              {image ? `Selected: ${image.name}` : 'Click to upload your image'}
            </p>
            <p className="text-gray-400 text-sm">
              PNG, JPG, GIF • Up to 10MB
            </p>
          </label>
        </div>
      </div>

      {/* Image Preview */}
      {imagePreview && (
        <div className="flex justify-center bg-gray-900/60 border border-gray-700 rounded-lg p-6">
          <img
            src={imagePreview}
            alt="Preview"
            className="max-h-72 object-contain rounded"
          />
        </div>
      )}

      {/* Prompt Input */}
      <div>
        <label className="block text-sm font-semibold text-gray-200 mb-3">
          Caption Hint (Optional)
        </label>
        <input
          type="text"
          placeholder="e.g., Professional, Casual, Technical..."
          value={prompt}
          onChange={(e) => setPrompt(e.target.value)}
          className="input-field"
        />
      </div>

      {/* Buttons Container */}
      <div className="flex gap-4 pt-4">
        <button
          type="submit"
          disabled={loading || !image}
          className="btn-primary flex-1 justify-center disabled:opacity-50 disabled:cursor-not-allowed"
        >
          {loading ? (
            <>
              <span className="inline-block h-4 w-4 animate-spin rounded-full border-2 border-purple-300 border-t-transparent"></span>
              Generating...
            </>
          ) : (
            <>
              ⚡ Generate Caption
            </>
          )}
        </button>
      </div>

      {/* Error Message */}
      {error && (
        <div className="p-4 bg-red-900/20 border border-red-700/50 rounded-lg">
          <p className="text-red-300 text-sm font-medium">⚠️ {error}</p>
        </div>
      )}

      {/* Caption Result */}
      {caption && (
        <div className="p-6 bg-purple-900/20 border border-purple-700/50 rounded-lg">
          <p className="text-purple-300 text-sm font-semibold mb-2">✅ Generated Caption</p>
          <p className="text-gray-200 leading-relaxed">{caption}</p>
        </div>
      )}
    </form>
  )
}