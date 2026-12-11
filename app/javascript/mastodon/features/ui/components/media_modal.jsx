import { useCallback } from 'react';

import PropTypes from 'prop-types';

import { defineMessages, injectIntl } from 'react-intl';

import classNames from 'classnames';

import ImmutablePropTypes from 'react-immutable-proptypes';
import ImmutablePureComponent from 'react-immutable-pure-component';
import { connect } from 'react-redux';

import ReactSwipeableViews from 'react-swipeable-views';

import ChevronLeftIcon from '@/material-icons/400-24px/chevron_left.svg?react';
import ChevronRightIcon from '@/material-icons/400-24px/chevron_right.svg?react';
import CloseIcon from '@/material-icons/400-24px/close.svg?react';
import DownloadIcon from '@/material-icons/400-24px/download.svg?react';
import FitScreenIcon from '@/material-icons/400-24px/fit_screen.svg?react';
import TagIcon from '@/material-icons/400-24px/tag.svg?react';
import ActualSizeIcon from '@/svg-icons/actual_size.svg?react';
import { openModal } from 'mastodon/actions/modal';
import { apiGetMediaTags, apiRemoveMediaTag } from 'mastodon/api/media_tags';
import { getAverageFromBlurhash } from 'mastodon/blurhash';
import { Avatar } from 'mastodon/components/avatar';
import { GIFV } from 'mastodon/components/gifv';
import { Icon }  from 'mastodon/components/icon';
import { IconButton } from 'mastodon/components/icon_button';
import { Footer } from 'mastodon/features/picture_in_picture/components/footer';
import { Video } from 'mastodon/features/video';
import { disableSwiping, me } from 'mastodon/initial_state';
import { handleMediaDownloadClick } from 'mastodon/utils/download_media';

import { ZoomableImage } from './zoomable_image';

const messages = defineMessages({
  close: { id: 'lightbox.close', defaultMessage: 'Close' },
  previous: { id: 'lightbox.previous', defaultMessage: 'Previous' },
  next: { id: 'lightbox.next', defaultMessage: 'Next' },
  zoomIn: { id: 'lightbox.zoom_in', defaultMessage: 'Zoom to actual size' },
  zoomOut: { id: 'lightbox.zoom_out', defaultMessage: 'Zoom to fit' },
  tagPeople: { id: 'lightbox.tag_people', defaultMessage: 'Tag people' },
  download: { id: 'lightbox.download', defaultMessage: 'Download original' },
});

const TaggedNames = ({ tags, mediaId, onRemove }) => {
  const handleRemove = useCallback(
    (accountId) => {
      apiRemoveMediaTag(mediaId, accountId)
        .then(() => onRemove(mediaId, accountId))
        .catch(() => undefined);
    },
    [mediaId, onRemove],
  );

  if (!tags || tags.length === 0) return null;

  return (
    <p className='media-modal__tagged-names'>
      {'With: '}
      {tags.map((tag, i) => {
        const name = tag.account?.display_name || tag.account?.username || tag.account_id;
        const isSelf = tag.account_id === me;
        return (
          <span key={tag.account_id}>
            {i > 0 && ', '}
            <span className='media-modal__tagged-person'>
              <Avatar account={tag.account} size={18} />
              {name}
            </span>
            {isSelf && (
              <button
                type='button'
                className='media-modal__untag-btn'
                onClick={() => handleRemove(tag.account_id)}
                title='Remove tag'
              >
                ×
              </button>
            )}
          </span>
        );
      })}
    </p>
  );
};

class MediaModal extends ImmutablePureComponent {

  static propTypes = {
    media: ImmutablePropTypes.list.isRequired,
    statusId: PropTypes.string,
    lang: PropTypes.string,
    index: PropTypes.number.isRequired,
    onClose: PropTypes.func.isRequired,
    intl: PropTypes.object.isRequired,
    onChangeBackgroundColor: PropTypes.func.isRequired,
    dispatch: PropTypes.func.isRequired,
    currentTime: PropTypes.number,
    autoPlay: PropTypes.bool,
    volume: PropTypes.number,
  };

  state = {
    index: null,
    navigationHidden: false,
    zoomedIn: false,
    mediaTags: {},
  };

  // A photo is fetched and saved in place (share sheet on a phone); the
  // link itself stays for videos and as the fallback.
  handleDownloadClick = (e) => {
    const current = this.props.media.get(this.getIndex());
    handleMediaDownloadClick(e, current && { type: current.get('type'), url: current.get('url'), id: current.get('id') });
  };

  handleZoomClick = () => {
    this.setState(prevState => ({
      zoomedIn: !prevState.zoomedIn,
    }));
  };

  handleZoomChange = (zoomedIn) => {
    this.setState({
      zoomedIn,
    });
  };

  handleSwipe = (index) => {
    this.setState({
      index: index % this.props.media.size,
      zoomedIn: false,
    });
  };

  handleTransitionEnd = () => {
    this.setState({
      zoomedIn: false,
    });
  };

  handleNextClick = () => {
    this.setState({
      index: (this.getIndex() + 1) % this.props.media.size,
      zoomedIn: false,
    });
  };

  handlePrevClick = () => {
    this.setState({
      index: (this.props.media.size + this.getIndex() - 1) % this.props.media.size,
      zoomedIn: false,
    });
  };

  handleChangeIndex = (e) => {
    const index = Number(e.currentTarget.getAttribute('data-index'));

    this.setState({
      index: index % this.props.media.size,
      zoomedIn: false,
    });
  };

  handleKeyDown = (e) => {
    switch(e.key) {
    case 'ArrowLeft':
      this.handlePrevClick();
      e.preventDefault();
      e.stopPropagation();
      break;
    case 'ArrowRight':
      this.handleNextClick();
      e.preventDefault();
      e.stopPropagation();
      break;
    }
  };

  componentDidMount () {
    window.addEventListener('keydown', this.handleKeyDown, false);

    this._sendBackgroundColor();
    this._fetchTagsForCurrent();
  }

  componentDidUpdate (prevProps, prevState) {
    const index = this.getIndex();
    const prevIndex = prevState.index !== null ? prevState.index : this.props.index;

    if (prevIndex !== index) {
      this._sendBackgroundColor();
      this._fetchTagsForCurrent();
    }
  }

  _fetchTagsForCurrent () {
    const { media } = this.props;
    const index = this.getIndex();
    const current = media.get(index);
    if (!current) return;
    const mediaId = current.get('id');
    if (!mediaId) return;
    if (this.state.mediaTags[mediaId] !== undefined) return;
    apiGetMediaTags(mediaId)
      .then(tags => {
        this.setState(prev => ({ mediaTags: { ...prev.mediaTags, [mediaId]: tags } }));
      })
      .catch(() => {
        this.setState(prev => ({ mediaTags: { ...prev.mediaTags, [mediaId]: [] } }));
      });
  }

  handleTagYourself = () => {
    const { media, dispatch } = this.props;
    const index = this.getIndex();
    const current = media.get(index);
    if (!current) return;
    dispatch(openModal({
      modalType: 'SELF_TAG',
      modalProps: {
        mediaId: current.get('id'),
        previewUrl: current.get('preview_url') || current.get('url'),
        onTagAdded: (tag) => {
          const mediaId = current.get('id');
          this.setState(prev => ({
            mediaTags: {
              ...prev.mediaTags,
              [mediaId]: [...(prev.mediaTags[mediaId] ?? []), tag],
            },
          }));
        },
      },
    }));
  };

  handleTagRemoved = (mediaId, accountId) => {
    this.setState(prev => ({
      mediaTags: {
        ...prev.mediaTags,
        [mediaId]: (prev.mediaTags[mediaId] ?? []).filter(t => t.account_id !== accountId),
      },
    }));
  };

  _sendBackgroundColor () {
    const { media, onChangeBackgroundColor } = this.props;
    const index = this.getIndex();
    const blurhash = media.getIn([index, 'blurhash']);

    if (blurhash) {
      const backgroundColor = getAverageFromBlurhash(blurhash);
      onChangeBackgroundColor(backgroundColor);
    }
  }

  componentWillUnmount () {
    window.removeEventListener('keydown', this.handleKeyDown);

    this.props.onChangeBackgroundColor(null);
  }

  getIndex () {
    return this.state.index !== null ? this.state.index : this.props.index;
  }

  handleToggleNavigation = () => {
    this.setState(prevState => ({
      navigationHidden: !prevState.navigationHidden,
    }));
  };

  setRef = c => {
    this.setState({
      viewportWidth: c?.clientWidth,
      viewportHeight: c?.clientHeight,
    });
  };

  render () {
    const { media, statusId, lang, intl, onClose } = this.props;
    const { navigationHidden, zoomedIn, viewportWidth, viewportHeight, mediaTags } = this.state;

    const index = this.getIndex();

    const leftNav  = media.size > 1 && <button tabIndex={0} className='media-modal__nav media-modal__nav--prev' onClick={this.handlePrevClick} aria-label={intl.formatMessage(messages.previous)}><Icon id='chevron-left' icon={ChevronLeftIcon} /></button>;
    const rightNav = media.size > 1 && <button tabIndex={0} className='media-modal__nav  media-modal__nav--next' onClick={this.handleNextClick} aria-label={intl.formatMessage(messages.next)}><Icon id='chevron-right' icon={ChevronRightIcon} /></button>;

    const content = media.map((image, idx) => {
      const width  = image.getIn(['meta', 'original', 'width']) || null;
      const height = image.getIn(['meta', 'original', 'height']) || null;
      const description = image.getIn(['translation', 'description']) || image.get('description');

      if (image.get('type') === 'image') {
        return (
          <ZoomableImage
            src={image.get('url')}
            blurhash={image.get('blurhash')}
            width={width}
            height={height}
            alt={description}
            lang={lang}
            key={image.get('url')}
            onClick={this.handleToggleNavigation}
            onDoubleClick={this.handleZoomClick}
            onClose={onClose}
            onZoomChange={this.handleZoomChange}
            zoomedIn={zoomedIn && idx === index}
          />
        );
      } else if (image.get('type') === 'video') {
        const { currentTime, autoPlay, volume } = this.props;

        return (
          <Video
            preview={image.get('preview_url')}
            blurhash={image.get('blurhash')}
            src={image.get('url')}
            frameRate={image.getIn(['meta', 'original', 'frame_rate'])}
            aspectRatio={`${image.getIn(['meta', 'original', 'width'])} / ${image.getIn(['meta', 'original', 'height'])}`}
            startTime={currentTime || 0}
            startPlaying={autoPlay || false}
            startVolume={volume || 1}
            onCloseVideo={onClose}
            detailed
            alt={description}
            lang={lang}
            key={image.get('url')}
          />
        );
      } else if (image.get('type') === 'gifv') {
        return (
          <GIFV
            src={image.get('url')}
            key={image.get('url')}
            alt={description}
            lang={lang}
            onClick={this.toggleNavigation}
          />
        );
      }

      return null;
    }).toArray();

    // you can't use 100vh, because the viewport height is taller
    // than the visible part of the document in some mobile
    // browsers when it's address bar is visible.
    // https://developers.google.com/web/updates/2016/12/url-bar-resizing
    const swipeableViewsStyle = {
      width: '100%',
      height: '100%',
    };

    const containerStyle = {
      alignItems: 'center', // center vertically
    };

    const navigationClassName = classNames('media-modal__navigation', {
      'media-modal__navigation--hidden': navigationHidden,
    });

    let pagination;

    if (media.size > 1) {
      pagination = media.map((item, i) => (
        <button key={i} className={classNames('media-modal__page-dot', { active: i === index })} data-index={i} onClick={this.handleChangeIndex}>
          {i + 1}
        </button>
      ));
    }

    const currentMedia = media.get(index);
    const mediaType = currentMedia.get('type');
    const currentMediaId = currentMedia.get('id');
    const zoomable = mediaType === 'image' && (currentMedia.getIn(['meta', 'original', 'width']) > viewportWidth || currentMedia.getIn(['meta', 'original', 'height']) > viewportHeight);
    const taggable = mediaType !== 'audio' && mediaType !== 'unknown' && !!currentMediaId;
    // Same-origin route that answers with `Content-Disposition: attachment`
    // (MediaController#download): a plain link to the storage host only
    // opens the file, because `download` is ignored cross-origin.
    const downloadUrl = currentMediaId ? `/media/${currentMediaId}/download` : null;
    const currentTags = currentMediaId ? (mediaTags[currentMediaId] ?? null) : null;
    // The description already reaches screen readers through alt, but it was
    // never shown to anyone looking at the photo. It sits with the other
    // bottom chrome so tapping the image hides it along with everything else.
    const currentDescription = currentMedia.getIn(['translation', 'description']) || currentMedia.get('description');

    return (
      <div className='modal-root__modal media-modal' ref={this.setRef}>
        <div className='media-modal__closer' role='presentation' onClick={onClose}>
          <ReactSwipeableViews
            style={swipeableViewsStyle}
            containerStyle={containerStyle}
            onChangeIndex={this.handleSwipe}
            onTransitionEnd={this.handleTransitionEnd}
            index={index}
            disabled={disableSwiping || zoomedIn}
          >
            {content}
          </ReactSwipeableViews>
        </div>

        <div className={navigationClassName}>
          <div className='media-modal__buttons'>
            {zoomable && <IconButton title={intl.formatMessage(zoomedIn ? messages.zoomOut : messages.zoomIn)} iconComponent={zoomedIn ? FitScreenIcon : ActualSizeIcon} onClick={this.handleZoomClick} />}
            {taggable && <IconButton title={intl.formatMessage(messages.tagPeople)} icon='tag' iconComponent={TagIcon} onClick={this.handleTagYourself} />}
            {downloadUrl && (
              <a className='icon-button' href={downloadUrl} download onClick={this.handleDownloadClick} title={intl.formatMessage(messages.download)} aria-label={intl.formatMessage(messages.download)}>
                <Icon id='download' icon={DownloadIcon} aria-hidden='true' />
              </a>
            )}
            <IconButton title={intl.formatMessage(messages.close)} icon='times' iconComponent={CloseIcon} onClick={onClose} />
          </div>

          {leftNav}
          {rightNav}

          <div className='media-modal__overlay'>
            {currentDescription && (
              <p className='media-modal__description' lang={lang}>
                {currentDescription}
              </p>
            )}
            {pagination && <ul className='media-modal__pagination'>{pagination}</ul>}
            {currentTags && currentTags.length > 0 && (
              <TaggedNames
                tags={currentTags}
                mediaId={currentMediaId}
                onRemove={this.handleTagRemoved}
              />
            )}
            {statusId && <Footer statusId={statusId} withOpenButton onClose={onClose} />}
          </div>
        </div>
      </div>
    );
  }

}

export default connect()(injectIntl(MediaModal));
