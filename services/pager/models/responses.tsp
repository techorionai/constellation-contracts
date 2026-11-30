import "@typespec/http";

using Http;

namespace Constellation.Pager;

/** A 200 response with the no-store headers. */
model PagerOk<T> {
  /** Status of the response. */
  @statusCode statusCode: 200;

  ...PagerNoStoreHeaders;

  /** The body. */
  @body body: T;
}

/** A 201 response with the no-store headers. */
model PagerCreated<T> {
  /** Status of the response. */
  @statusCode statusCode: 201;

  ...PagerNoStoreHeaders;

  /** The new resource. */
  @body body: T;
}

/** A 202 response with the no-store headers. */
model PagerAccepted<T> {
  /** Status of the response. */
  @statusCode statusCode: 202;

  ...PagerNoStoreHeaders;

  /** The accepted resource. */
  @body body: T;
}

/** A 204 response with the no-store headers. */
model PagerNoContent {
  /** Status of the response. */
  @statusCode statusCode: 204;

  ...PagerNoStoreHeaders;
}
