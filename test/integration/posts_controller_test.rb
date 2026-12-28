require "test_helper"

class PostsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @post = posts(:one)
  end

  test "should get index" do
    get posts_url

    assert_response :success
  end

  test "should show post" do
    get post_url(@post)

    assert_response :success
    assert_select ".site-nav a[aria-current]", count: 1, text: "Posts"
  end

  test "show links each tag to its tag page" do
    get post_url(@post)

    assert_select "p.tags a[href=?]", tag_path(tags(:one)), text: "one"
  end

  test "show 404s for an unpublished post when signed out" do
    get post_url(posts(:unpublished_post))

    assert_response :not_found
  end

  test "show previews an unpublished post when signed in" do
    login_user
    get post_url(posts(:unpublished_post))

    assert_response :success
    assert_select ".post-meta", "Not published"
  end

  test "show advertises its markdown version" do
    get post_url(@post)

    assert_select "head link[rel=alternate][type='text/markdown'][href=?]", post_url(@post, format: :md)
  end

  test "index has no markdown version to advertise" do
    get posts_url

    assert_select "link[type='text/markdown']", count: 0
  end

  test "show returns markdown for .md requests" do
    get post_url(@post, format: :md)

    assert_response :success
    assert_equal "text/markdown", response.media_type
    assert_equal @post.to_markdown, response.body
  end

  test "show links embedded images with absolute urls in markdown" do
    blob = ActiveStorage::Blob.create_and_upload!(
      io: StringIO.new("png"), filename: "shot.png", content_type: "image/png", identify: false
    )
    @post.update!(content: ActionText::Attachment.from_attachable(blob).to_html)
    get post_url(@post, format: :md)

    assert_match %r{!\[shot\.png\]\(http://www\.example\.com/rails/active_storage/\S+/shot\.png\)}, response.body
  end

  test "show 404s for an unpublished post's markdown when signed out" do
    get post_url(posts(:unpublished_post), format: :md)

    assert_response :not_found
  end
end
