class Post < ApplicationRecord
  # Anchored at both ends, and pinned to https, so a video_url can never carry a
  # javascript: scheme into the "Watch on YouTube" href in posts/_video.
  YOUTUBE_URL = %r{\Ahttps://(?:www\.)?youtube\.com/(?:watch\?v=|embed/)([A-Za-z0-9_-]{11})(?:[&?#]\S*)?\z}

  enum :kind, ["post", "talk"].index_by(&:itself), validate: true

  has_rich_text :content

  has_many :taggings, dependent: :destroy
  has_many :tags, through: :taggings

  validates :title, presence: true
  validates :content, presence: true, unless: :talk?
  validates :video_url, presence: true, if: :talk?
  validates :video_url, format: { with: YOUTUBE_URL }, allow_blank: true

  scope :published, -> { where.not(published_at: nil) }
  scope :unpublished, -> { where(published_at: nil) }

  def youtube_id
    video_url.to_s[YOUTUBE_URL, 1]
  end

  def publish
    published_at.present?
  end

  def publish=(value)
    if ActiveRecord::Type::Boolean.new.cast(value)
      self.published_at ||= Time.current
    else
      self.published_at = nil
    end
  end

  def tags_input=(tag_names)
    self.tags = tag_names.split(",").filter_map do |name|
      Tag.where(name: name.parameterize).first_or_create! if name.present?
    end
  end

  def tags_input
    tags.map(&:name).join(",")
  end

  # The whole post as a Markdown document, mirroring posts/show.html.erb.
  # attachment_links needs a rendering context, so only pass it from a controller.
  def to_markdown(attachment_links: false)
    [
      # Titles can hold inline HTML; summaries are plain text.
      "# #{ActionText::Content.new(title).to_markdown}",
      markdown_dateline,
      ActionText::MarkdownConversion.escape_markdown_text(summary.to_s),
      talk? ? "[Watch on YouTube](#{video_url})" : content.to_markdown(attachment_links: attachment_links),
      markdown_tags
    ].compact_blank.join("\n\n") << "\n"
  end

  def to_param
    "#{id}-#{title}".parameterize
  end

  private

  def markdown_dateline
    return if talk?

    publish ? published_at.strftime("Published %B %-d, %Y") : "Not published"
  end

  def markdown_tags
    "Tagged #{tags.map(&:name).join(', ')}" if tags.any?
  end
end
