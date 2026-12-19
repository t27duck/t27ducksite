# The markdown-conversion migrations stored image attachments with an sgid but
# no url. Lexxy can only show an image attachment in the editor when it has a
# url, so give those the blob redirect path -- the same route Lexxy stores for
# its own uploads, minus the host. Adding the attribute is harmless, so there's
# nothing to undo.
class AddUrlsToLegacyActionTextAttachments < ActiveRecord::Migration[8.1]
  def up
    url_helpers = Rails.application.routes.url_helpers

    ActionText::RichText.where("body LIKE ?", "%<action-text-attachment%").find_each do |rich_text|
      changed = false

      fragment = rich_text.body.fragment.replace(ActionText::Attachment.tag_name) do |node|
        if node["url"].blank?
          attachable = ActionText::Attachable.from_node(node)

          if attachable.is_a?(ActiveStorage::Blob) && attachable.image?
            node["url"] = url_helpers.rails_blob_path(attachable, only_path: true)
            changed = true
          end
        end

        node
      end

      rich_text.update!(body: fragment.to_html) if changed
    end
  end

  def down
  end
end
