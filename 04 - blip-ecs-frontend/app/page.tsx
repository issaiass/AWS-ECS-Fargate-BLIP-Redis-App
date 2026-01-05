import UploadForm from './components/UploadForm'

export default function HomePage() {
  return (
    <main className="min-h-screen flex flex-col items-center justify-center px-4 py-16">
      {/* Hero Section */}
      <div className="text-center mb-16 max-w-3xl">
        <div className="mb-6 flex justify-center">
          <span className="badge">✨ AI-Powered Image Captions</span>
        </div>

        <h1 className="section-heading mb-4">
          Intelligent Image Captioning
        </h1>

        <p className="section-subheading mb-8">
          Generate professional, accurate captions for your images using advanced AI technology. Perfect for content creators, marketers, and businesses.
        </p>
      </div>

      {/* Main Form Card */}
      <div className="w-full max-w-2xl bg-gray-900/40 backdrop-blur-md border border-gray-800 rounded-xl p-10">
        <UploadForm />
      </div>
    </main>
  )
}